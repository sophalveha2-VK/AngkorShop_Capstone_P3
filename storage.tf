# B6 - Private, versioned S3 bucket for product images
# Learner Lab SCP blocks s3:GetBucketObjectLockConfiguration used by aws_s3_bucket,
# so terraform_data handles bucket create/delete via AWS CLI while Terraform manages
# Block Public Access, Versioning, and Encryption natively.

locals {
  bucket_name = "angkorshop-cap-${lower(var.group)}-${var.bucket_suffix}"
}

resource "terraform_data" "images_bucket" {
  input = {
    bucket = local.bucket_name
    region = var.region
  }

  provisioner "local-exec" {
    command = <<-EOT
      if ! aws s3api head-bucket --bucket "${self.input.bucket}" 2>/dev/null; then
        if [ "${self.input.region}" = "us-east-1" ]; then
          aws s3api create-bucket --bucket "${self.input.bucket}" --region "${self.input.region}"
        else
          aws s3api create-bucket --bucket "${self.input.bucket}" --region "${self.input.region}" \
            --create-bucket-configuration LocationConstraint="${self.input.region}"
        fi
      fi
    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
      python3 -c '
import json, subprocess, sys
b = sys.argv[1]
r = subprocess.run(["aws", "s3api", "list-object-versions", "--bucket", b, "--output", "json"], capture_output=True, text=True)
if r.returncode == 0 and r.stdout.strip():
    d = json.loads(r.stdout)
    for x in d.get("Versions", []) + d.get("DeleteMarkers", []):
        subprocess.run(["aws", "s3api", "delete-object", "--bucket", b, "--key", x["Key"], "--version-id", x["VersionId"]], check=False)
subprocess.run(["aws", "s3api", "delete-bucket", "--bucket", b], check=False)
' "${self.input.bucket}"
    EOT
  }
}

resource "aws_s3_bucket_public_access_block" "images" {
  bucket                  = local.bucket_name
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  depends_on = [terraform_data.images_bucket]
}

# Keeps old copies, so deleted or overwritten files can be restored (T6a)
resource "aws_s3_bucket_versioning" "images" {
  bucket = local.bucket_name

  versioning_configuration {
    status = "Enabled"
  }

  depends_on = [terraform_data.images_bucket]
}

resource "aws_s3_bucket_server_side_encryption_configuration" "images" {
  bucket = local.bucket_name

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }

  depends_on = [terraform_data.images_bucket]
}
