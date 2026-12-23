# AngkorShop Capstone - Group 1, Project P3 (Resilience and Operations)

Terraform build of B1-B10 plus the P3 monitoring extras, for the AWS Academy Learner Lab.

## What it creates
- VPC 10.50.0.0/16, two AZs, six subnets, internet gateway, one NAT gateway
- Internet-facing ALB (HTTP 80, health check `/health`)
- Auto Scaling group (2-4 x t3.micro, Amazon Linux 2023, private subnets, CPU target 50%)
- Private RDS MySQL (db.t3.micro, Single-AZ, 20 GB gp2)
- Private, versioned S3 bucket
- SNS email topic, 5 CloudWatch alarms, 1 dashboard

## Requirements
- Terraform 1.5 or newer, AWS CLI v2, active Learner Lab credentials

## Variables
| Name | How to set | Default |
|---|---|---|
| db_password (sensitive) | `export TF_VAR_db_password=...` | none |
| alert_email | `export TF_VAR_alert_email=...` | none |
| bucket_suffix (4 digits) | `export TF_VAR_bucket_suffix=1234` | none |
| region | `-var region=...` | us-east-1 |
| group | `-var group=...` | G1 |

## Run
```bash
read -rsp "DB password: " TF_VAR_db_password; export TF_VAR_db_password; echo
export TF_VAR_alert_email="you@example.com"
export TF_VAR_bucket_suffix="1234"
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```
Confirm the SNS subscription email, then open `http://$(terraform output -raw alb_dns_name)/`.

## Destroy (end of every session)
First delete anything created outside Terraform (restored DB instance, manual snapshot). Then:
```bash
terraform destroy
terraform state list   # must print nothing
```
The same three TF_VAR values must be set when destroying.

## Notes
- Design Region is ap-southeast-1; the lab build uses us-east-1.
- One NAT gateway keeps lab cost low; production would use one per AZ.
- RDS is Single-AZ because Multi-AZ is blocked in Learner Lab.
- Traffic is HTTP only, as the brief specifies; production would add HTTPS with ACM.
