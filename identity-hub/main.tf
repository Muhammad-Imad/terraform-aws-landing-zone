###############################################################################
# Identity hub: IAM Identity Center (AWS SSO) permission sets and account
# assignments, managed from the organization management account.
#
# Assumes IAM Identity Center is already enabled and an identity source
# (e.g. an external IdP federated via SCIM) is configured. This root manages
# the permission sets and binds Identity Store principals to accounts.
###############################################################################

module "iam_identity_center" {
  source = "../modules/iam-identity-center"

  permission_sets = var.permission_sets
  assignments     = var.assignments

  tags = var.tags
}
