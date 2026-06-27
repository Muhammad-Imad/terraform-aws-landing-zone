terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

##########################################################################
# Security Hub organization configuration.
#
# This module is intended to run in the Security Hub delegated administrator
# (audit) account. Registration of this account as the Security Hub delegated
# administrator is performed in the management account
# (aws_securityhub_organization_admin_account) and is a prerequisite for the
# resources below.
##########################################################################

data "aws_region" "current" {}

data "aws_partition" "current" {}

# Enable Security Hub in the delegated administrator account.
resource "aws_securityhub_account" "this" {
  control_finding_generator = var.control_finding_generator
  auto_enable_controls      = true
}

# Organization-wide onboarding behavior for member accounts.
resource "aws_securityhub_organization_configuration" "this" {
  auto_enable           = var.auto_enable_new_accounts
  auto_enable_standards = var.enable_default_standards ? "DEFAULT" : "NONE"

  depends_on = [aws_securityhub_account.this]
}

# Subscribe to explicitly requested standards in the delegated admin account.
resource "aws_securityhub_standards_subscription" "this" {
  for_each = toset(var.standards_arns)

  standards_arn = each.value

  depends_on = [aws_securityhub_account.this]
}

# Cross-region finding aggregator so all findings roll up to this region.
resource "aws_securityhub_finding_aggregator" "this" {
  count = var.enable_finding_aggregator ? 1 : 0

  linking_mode = var.aggregation_linking_mode

  depends_on = [aws_securityhub_account.this]
}
