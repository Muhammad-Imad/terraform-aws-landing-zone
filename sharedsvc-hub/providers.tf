terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# Assume the Terraform execution role in the shared services member account.
provider "aws" {
  region = var.home_region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.terraform_execution_role}"
  }

  default_tags {
    tags = var.tags
  }
}
