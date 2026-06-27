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
# Account baseline: secure-by-default account settings applied to every member
# account (default EBS encryption, S3 account public access block, IAM
# password policy).
###############################################################################

# -----------------------------------------------------------------------------
# Default EBS encryption
# -----------------------------------------------------------------------------
resource "aws_ebs_encryption_by_default" "this" {
  count   = var.enable_default_ebs_encryption ? 1 : 0
  enabled = true
}

resource "aws_ebs_default_kms_key" "this" {
  count   = var.enable_default_ebs_encryption && var.ebs_kms_key_arn != null ? 1 : 0
  key_arn = var.ebs_kms_key_arn
}

# -----------------------------------------------------------------------------
# S3 account-level Block Public Access
# -----------------------------------------------------------------------------
resource "aws_s3_account_public_access_block" "this" {
  count = var.enable_s3_account_public_access_block ? 1 : 0

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------------
# IAM password policy
# -----------------------------------------------------------------------------
resource "aws_iam_account_password_policy" "this" {
  count = var.manage_iam_password_policy ? 1 : 0

  minimum_password_length        = var.password_policy.minimum_password_length
  require_lowercase_characters   = var.password_policy.require_lowercase_characters
  require_uppercase_characters   = var.password_policy.require_uppercase_characters
  require_numbers                = var.password_policy.require_numbers
  require_symbols                = var.password_policy.require_symbols
  allow_users_to_change_password = var.password_policy.allow_users_to_change_password
  max_password_age               = var.password_policy.max_password_age
  password_reuse_prevention      = var.password_policy.password_reuse_prevention
  hard_expiry                    = var.password_policy.hard_expiry
}
