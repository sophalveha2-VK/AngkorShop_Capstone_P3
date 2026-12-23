# B1 - Terraform and provider versions, Region, and default tags
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0" # any 6.x release, never 7.x
    }
  }
}

# Credentials come from ~/.aws/credentials or AWS_* variables, never from code
provider "aws" {
  region = var.region

  # Added automatically to every taggable resource created by Terraform
  default_tags {
    tags = local.common_tags
  }
}
