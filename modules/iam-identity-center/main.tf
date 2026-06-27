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
# IAM Identity Center (AWS SSO): permission sets and account assignments.
#
# Assumes IAM Identity Center is already enabled in the management account and
# an identity source (e.g. external IdP via SCIM) is configured. This module
# manages permission sets and their assignment to accounts.
###############################################################################

data "aws_ssoadmin_instances" "this" {}

locals {
  instance_arn      = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
}

# -----------------------------------------------------------------------------
# Permission sets
# -----------------------------------------------------------------------------
resource "aws_ssoadmin_permission_set" "this" {
  for_each = var.permission_sets

  name             = each.key
  description      = each.value.description
  instance_arn     = local.instance_arn
  session_duration = each.value.session_duration
  tags             = var.tags
}

# Managed policy attachments (flattened across permission set x policy ARN).
locals {
  managed_policy_attachments = {
    for pair in flatten([
      for ps_key, ps in var.permission_sets : [
        for arn in ps.managed_policy_arns : {
          key            = "${ps_key}:${arn}"
          permission_set = ps_key
          policy_arn     = arn
        }
      ]
    ]) : pair.key => pair
  }
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each = local.managed_policy_attachments

  instance_arn       = local.instance_arn
  managed_policy_arn = each.value.policy_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
}

# Inline policies
resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  for_each = {
    for k, ps in var.permission_sets : k => ps
    if ps.inline_policy != null
  }

  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn
  inline_policy      = each.value.inline_policy
}

# Permissions boundaries
resource "aws_ssoadmin_permissions_boundary_attachment" "this" {
  for_each = {
    for k, ps in var.permission_sets : k => ps
    if ps.permissions_boundary != null
  }

  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn

  permissions_boundary {
    managed_policy_arn = each.value.permissions_boundary
  }
}

# -----------------------------------------------------------------------------
# Account assignments
# -----------------------------------------------------------------------------
resource "aws_ssoadmin_account_assignment" "this" {
  for_each = var.assignments

  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn

  principal_id   = each.value.principal_id
  principal_type = each.value.principal_type

  target_id   = each.value.account_id
  target_type = "AWS_ACCOUNT"
}
