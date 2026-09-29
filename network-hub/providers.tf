terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

###############################################################################
# Multi-region providers
#
# Terraform provider aliases must be static, so the three region "slots"
# (primary / secondary / tertiary) are fixed here and the actual AWS region of
# each slot comes from var.regions. Every slot assumes the same execution role
# in the network account. Whether a slot deploys anything is controlled by
# var.regions.<slot>.enabled.
###############################################################################

provider "aws" {
  alias  = "primary"
  region = var.regions.primary.region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.terraform_execution_role}"
  }

  default_tags {
    tags = var.tags
  }
}

provider "aws" {
  alias  = "secondary"
  region = var.regions.secondary.region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.terraform_execution_role}"
  }

  default_tags {
    tags = var.tags
  }
}

provider "aws" {
  alias  = "tertiary"
  region = var.regions.tertiary.region

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.terraform_execution_role}"
  }

  default_tags {
    tags = var.tags
  }
}
