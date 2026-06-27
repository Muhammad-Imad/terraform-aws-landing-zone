terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# IAM Identity Center is administered from the organization management account,
# so this root runs with management-account credentials directly (no assume_role).
provider "aws" {
  region = var.home_region

  default_tags {
    tags = var.tags
  }
}
