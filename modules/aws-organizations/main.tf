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
# AWS Organizations: org, OUs (two levels), and member accounts.
###############################################################################

resource "aws_organizations_organization" "this" {
  aws_service_access_principals = var.aws_service_access_principals
  enabled_policy_types          = var.enabled_policy_types
  feature_set                   = "ALL"
}

locals {
  root_id = aws_organizations_organization.this.roots[0].id

  # Flatten nested child OUs into a single keyed map "<parent>/<child>".
  child_ous = {
    for pair in flatten([
      for parent_key, parent in var.organizational_units : [
        for child_key, child in parent.children : {
          key        = "${parent_key}/${child_key}"
          name       = child.name
          parent_key = parent_key
        }
      ]
    ]) : pair.key => pair
  }
}

# -----------------------------------------------------------------------------
# Top-level OUs
# -----------------------------------------------------------------------------
resource "aws_organizations_organizational_unit" "top" {
  for_each = var.organizational_units

  name      = each.value.name
  parent_id = local.root_id
  tags      = var.tags
}

# -----------------------------------------------------------------------------
# Nested OUs
# -----------------------------------------------------------------------------
resource "aws_organizations_organizational_unit" "child" {
  for_each = local.child_ous

  name      = each.value.name
  parent_id = aws_organizations_organizational_unit.top[each.value.parent_key].id
  tags      = var.tags
}

# -----------------------------------------------------------------------------
# Member accounts
# -----------------------------------------------------------------------------
locals {
  ou_ids = merge(
    { for k, ou in aws_organizations_organizational_unit.top : k => ou.id },
    { for k, ou in aws_organizations_organizational_unit.child : k => ou.id },
  )
}

resource "aws_organizations_account" "this" {
  for_each = var.accounts

  name      = each.value.name
  email     = each.value.email
  parent_id = local.ou_ids[each.value.ou]
  role_name = each.value.role_name

  # New accounts are created with IAM user/role billing access enabled; the
  # account is not closed when removed from Terraform state (safety).
  iam_user_access_to_billing = "ALLOW"
  close_on_deletion          = false

  tags = var.tags

  lifecycle {
    # Account email and name changes require manual coordination with AWS.
    ignore_changes = [role_name]
  }
}
