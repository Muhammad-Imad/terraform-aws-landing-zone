###############################################################################
# Log Archive hub
#
# Runs in the Log Archive member account. This account owns the immutable,
# centralized destination for the organization CloudTrail: an encrypted,
# versioned S3 bucket with a dedicated KMS CMK, access logging and lifecycle
# management. The organization trail itself is created from the management /
# delegated-admin context (create_org_trail = false here) so that this account
# only owns the delivery target, not the trail's lifecycle.
###############################################################################

# Secure-by-default baseline for the Log Archive account itself.
module "account_baseline" {
  source = "../modules/account-baseline"

  enable_default_ebs_encryption         = true
  enable_s3_account_public_access_block = true
  manage_iam_password_policy            = true
}

module "org_cloudtrail" {
  source = "../modules/org-cloudtrail"

  org_id                     = var.org_id
  management_account_id      = var.management_account_id
  log_retention_days         = var.log_retention_days
  transition_to_glacier_days = var.transition_to_glacier_days
  enable_log_file_validation = true

  # The destination bucket + KMS key live here; the org trail is provisioned
  # from the management/delegated-admin account that owns trail configuration.
  create_org_trail = false

  tags = var.tags
}
