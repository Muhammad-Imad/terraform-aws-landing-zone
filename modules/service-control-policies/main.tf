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
# Service Control Policies (SCPs)
#
# Each policy is rendered from a data.aws_iam_policy_document, created as an
# aws_organizations_policy, and attached to every target in var.target_ids.
# Policies are only created when their corresponding feature flag is enabled.
###############################################################################

locals {
  # Map of enabled policy friendly name => policy ID. Only policies whose
  # feature flag is set are created (count) and therefore indexable here.
  policy_ids = merge(
    var.deny_leave_org ? { deny_leave_org = aws_organizations_policy.deny_leave_org[0].id } : {},
    var.deny_root_user ? { deny_root_user = aws_organizations_policy.deny_root_user[0].id } : {},
    var.require_imdsv2 ? { require_imdsv2 = aws_organizations_policy.require_imdsv2[0].id } : {},
    var.region_restriction ? { region_restriction = aws_organizations_policy.region_restriction[0].id } : {},
  )

  # Cartesian product of enabled policies x targets, keyed for_each-friendly.
  attachments = {
    for pair in flatten([
      for policy_key, policy_id in local.policy_ids : [
        for target_key, target_id in var.target_ids : {
          key       = "${policy_key}:${target_key}"
          policy_id = policy_id
          target_id = target_id
        }
      ]
    ]) : pair.key => pair
  }
}

# -----------------------------------------------------------------------------
# Deny leaving the organization
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "deny_leave_org" {
  count = var.deny_leave_org ? 1 : 0

  statement {
    sid       = "DenyLeaveOrganization"
    effect    = "Deny"
    actions   = ["organizations:LeaveOrganization"]
    resources = ["*"]
  }
}

resource "aws_organizations_policy" "deny_leave_org" {
  count = var.deny_leave_org ? 1 : 0

  name        = "deny-leave-organization"
  description = "Prevents member accounts from leaving the organization."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_leave_org[0].json
  tags        = var.tags
}

# -----------------------------------------------------------------------------
# Deny root user actions
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "deny_root_user" {
  count = var.deny_root_user ? 1 : 0

  statement {
    sid       = "DenyRootUser"
    effect    = "Deny"
    actions   = ["*"]
    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::*:root"]
    }
  }
}

resource "aws_organizations_policy" "deny_root_user" {
  count = var.deny_root_user ? 1 : 0

  name        = "deny-root-user"
  description = "Denies all actions performed using the account root user."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_root_user[0].json
  tags        = var.tags
}

# -----------------------------------------------------------------------------
# Require IMDSv2
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "require_imdsv2" {
  count = var.require_imdsv2 ? 1 : 0

  # Deny RunInstances unless instance metadata tokens are required (IMDSv2).
  statement {
    sid       = "DenyRunInstanceWithoutImdsv2"
    effect    = "Deny"
    actions   = ["ec2:RunInstances"]
    resources = ["arn:aws:ec2:*:*:instance/*"]

    condition {
      test     = "StringNotEquals"
      variable = "ec2:MetadataHttpTokens"
      values   = ["required"]
    }
  }

  # Deny modifying an existing instance's metadata options to weaken IMDSv2.
  statement {
    sid       = "DenyWeakeningMetadataOptions"
    effect    = "Deny"
    actions   = ["ec2:ModifyInstanceMetadataOptions"]
    resources = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "ec2:MetadataHttpTokens"
      values   = ["required"]
    }
  }
}

resource "aws_organizations_policy" "require_imdsv2" {
  count = var.require_imdsv2 ? 1 : 0

  name        = "require-imdsv2"
  description = "Requires IMDSv2 (token-backed instance metadata) on EC2 instances."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.require_imdsv2[0].json
  tags        = var.tags
}

# -----------------------------------------------------------------------------
# Region restriction
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "region_restriction" {
  count = var.region_restriction ? 1 : 0

  statement {
    sid    = "DenyOutsideApprovedRegions"
    effect = "Deny"
    not_actions = [
      # Global / region-agnostic services must remain reachable regardless of
      # the region in which the request is signed.
      "iam:*",
      "organizations:*",
      "route53:*",
      "cloudfront:*",
      "waf:*",
      "wafv2:*",
      "support:*",
      "trustedadvisor:*",
      "sts:*",
      "globalaccelerator:*",
      "budgets:*",
      "ce:*",
      "cur:*",
      "health:*",
      "shield:*",
    ]
    resources = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = var.allowed_regions
    }
  }
}

resource "aws_organizations_policy" "region_restriction" {
  count = var.region_restriction ? 1 : 0

  name        = "region-restriction"
  description = "Denies regional API calls outside of the approved AWS regions."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.region_restriction[0].json
  tags        = var.tags
}

# -----------------------------------------------------------------------------
# Attachments
# -----------------------------------------------------------------------------
resource "aws_organizations_policy_attachment" "this" {
  for_each = local.attachments

  policy_id = each.value.policy_id
  target_id = each.value.target_id
}
