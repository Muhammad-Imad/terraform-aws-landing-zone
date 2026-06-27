###############################################################################
# Audit hub
#
# Runs in the Audit account, which is the delegated administrator for the
# organization's security services. The delegated-admin REGISTRATION (i.e.
# `aws_guardduty_organization_admin_account`, `aws_securityhub_organization_admin_account`,
# and the AWS Config / Security Hub delegated-admin enablement) is performed
# from the MANAGEMENT account — see organization-hub. This root then configures
# the org-wide behavior from within the delegated-admin account:
#   - GuardDuty detector + organization auto-enable + protection features
#   - Security Hub account + organization config + cross-region finding aggregator
#   - AWS Config recorder/delivery for this account + organization aggregator
###############################################################################

# Secure-by-default baseline for the Audit account itself.
module "account_baseline" {
  source = "../modules/account-baseline"

  enable_default_ebs_encryption         = true
  enable_s3_account_public_access_block = true
  manage_iam_password_policy            = true
}

module "guardduty_org" {
  source = "../modules/guardduty-org"

  auto_enable_organization_members = "ALL"
  enable_s3_protection             = true
  enable_kubernetes_protection     = true
  enable_malware_protection        = true
  finding_publishing_frequency     = "FIFTEEN_MINUTES"

  tags = var.tags
}

module "securityhub_org" {
  source = "../modules/securityhub-org"

  enable_default_standards  = false
  auto_enable_new_accounts  = true
  control_finding_generator = "SECURITY_CONTROL"
  standards_arns            = var.securityhub_standards_arns

  enable_finding_aggregator = true
  aggregation_linking_mode  = "ALL_REGIONS"

  tags = var.tags
}

module "aws_config_org" {
  source = "../modules/aws-config-org"

  aggregator_name               = "org-config-aggregator"
  all_regions                   = true
  include_global_resource_types = true
  s3_bucket_name                = var.config_central_bucket_name
  config_role_arn               = null

  tags = var.tags
}
