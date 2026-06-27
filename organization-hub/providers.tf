terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# The organization-hub runs from the AWS Organizations management (root)
# account. AWS Organizations, OUs, and SCPs can only be managed from the
# management account, so this root intentionally uses the management-account
# credentials directly — there is no assume_role here.
provider "aws" {
  region = var.home_region

  default_tags {
    tags = var.tags
  }
}
