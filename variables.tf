variable "region" {
  description = "Build Region (the design Region is ap-southeast-1; Learner Lab only allows us-east-1/us-west-2)"
  type        = string
  default     = "us-east-1"
}

variable "group" {
  description = "Group tag value"
  type        = string
  default     = "G1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.50.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.50.1.0/24", "10.50.2.0/24"] # [AZ a, AZ b]
}

variable "app_subnet_cidrs" {
  type    = list(string)
  default = ["10.50.11.0/24", "10.50.12.0/24"]
}

variable "db_subnet_cidrs" {
  type    = list(string)
  default = ["10.50.21.0/24", "10.50.22.0/24"]
}

# Set with: export TF_VAR_db_password=...   (never in a .tf or .tfvars file)
variable "db_password" {
  description = "RDS master password"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8 && length(var.db_password) <= 41 && !can(regex("[/\"@ ]", var.db_password))
    error_message = "db_password must be 8-41 characters with no /, \", @ or space."
  }
}

# Set with: export TF_VAR_alert_email=...
variable "alert_email" {
  description = "Email address that receives SNS alarm notifications"
  type        = string

  validation {
    condition     = can(regex("^[^@ ]+@[^@ ]+\\.[^@ ]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}

# Set with: export TF_VAR_bucket_suffix=1234   (keep the same value all session)
variable "bucket_suffix" {
  description = "Random 4 digits that make the S3 bucket name globally unique"
  type        = string

  validation {
    condition     = can(regex("^[0-9]{4}$", var.bucket_suffix))
    error_message = "bucket_suffix must be exactly 4 digits."
  }
}

# Values reused across files
locals {
  name = "angkorshop-${lower(var.group)}" # e.g. angkorshop-g1
  azs  = ["${var.region}a", "${var.region}b"]

  common_tags = {
    Project = "angkorshop-capstone"
    Group   = var.group
  }
}
