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
# GuardDuty organization configuration.
#
# This module is intended to run in the GuardDuty delegated administrator
# (audit) account. Registration of this account as the GuardDuty delegated
# administrator is performed in the management account
# (aws_guardduty_organization_admin_account) and is a prerequisite for the
# resources below.
##########################################################################

locals {
  # Map of org-level feature name => enabled flag. Feature auto-enable status
  # is expressed as "ALL" / "NONE" to mirror the org member auto-enable model.
  org_features = {
    S3_DATA_EVENTS         = var.enable_s3_protection
    EKS_AUDIT_LOGS         = var.enable_kubernetes_protection
    EBS_MALWARE_PROTECTION = var.enable_malware_protection
  }
}

# Detector for the delegated administrator account itself.
resource "aws_guardduty_detector" "this" {
  enable                       = true
  finding_publishing_frequency = var.finding_publishing_frequency

  tags = var.tags
}

# Enable detector features on the delegated administrator's own detector.
resource "aws_guardduty_detector_feature" "this" {
  for_each = {
    for name, enabled in local.org_features : name => enabled if enabled
  }

  detector_id = aws_guardduty_detector.this.id
  name        = each.key
  status      = "ENABLED"
}

# Organization-wide auto-enable behavior for member accounts.
resource "aws_guardduty_organization_configuration" "this" {
  detector_id = aws_guardduty_detector.this.id

  auto_enable_organization_members = var.auto_enable_organization_members
}

# Organization-wide auto-enable behavior per feature for member accounts.
resource "aws_guardduty_organization_configuration_feature" "this" {
  for_each = local.org_features

  detector_id = aws_guardduty_detector.this.id
  name        = each.key
  auto_enable = each.value ? "ALL" : "NONE"

  depends_on = [aws_guardduty_organization_configuration.this]
}
