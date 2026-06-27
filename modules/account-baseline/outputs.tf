output "default_ebs_encryption_enabled" {
  description = "Whether account-wide default EBS encryption is enabled."
  value       = var.enable_default_ebs_encryption
}

output "s3_public_access_block_enabled" {
  description = "Whether the account-level S3 Block Public Access settings are enabled."
  value       = var.enable_s3_account_public_access_block
}

output "iam_password_policy_managed" {
  description = "Whether the IAM password policy is managed by this module."
  value       = var.manage_iam_password_policy
}
