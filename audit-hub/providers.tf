terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# Assume an execution role into the Audit (delegated-administrator) member
# account. The role is assumed from whatever identity runs Terraform (typically
# a CI principal or an IAM Identity Center permission set in the management
# account).
provider "aws" {
  region = var.home_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.terraform_execution_role}"
  }

  default_tags {
    tags = var.tags
  }
}
