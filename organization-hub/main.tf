###############################################################################
# organization-hub
#
# Establishes the AWS Organization from the management (root) account:
#   - Organization with trusted access for the security/identity services.
#   - The OU hierarchy (Security, Infrastructure, Workloads/{Prod,NonProd},
#     Sandbox, Suspended).
#   - Member accounts placed into their OUs.
#   - Org-wide guardrails via Service Control Policies.
###############################################################################

module "organizations" {
  source = "../modules/aws-organizations"

  organizational_units = var.organizational_units
  accounts             = var.accounts
  tags                 = var.tags
}

# Service Control Policies are attached at the org root (so every account
# inherits the baseline guardrails) and to the Sandbox OU as an explicit,
# named target to illustrate per-OU attachment.
module "service_control_policies" {
  source = "../modules/service-control-policies"

  deny_leave_org     = var.enable_deny_leave_org_scp
  deny_root_user     = var.enable_deny_root_user_scp
  require_imdsv2     = var.enable_require_imdsv2_scp
  region_restriction = var.enable_region_restriction_scp

  allowed_regions = var.allowed_regions

  target_ids = {
    root      = module.organizations.root_id
    workloads = module.organizations.ou_ids["workloads"]
    sandbox   = module.organizations.ou_ids["sandbox"]
  }

  tags = var.tags
}

# Terraform executor roles (lz-tf-plan / lz-tf-apply) in every member account
# of the listed OUs, including accounts vended later. These are the roles the
# GitHub OIDC CI roles in the CI/CD account hop into.
module "terraform_executor_roles" {
  source = "../modules/terraform-executor-roles"
  count  = var.cicd_account_id != null ? 1 : 0

  cicd_account_id   = var.cicd_account_id
  deployment_region = var.home_region
  target_ou_ids     = [for ou in var.executor_role_target_ous : module.organizations.ou_ids[ou]]

  tags = var.tags
}
