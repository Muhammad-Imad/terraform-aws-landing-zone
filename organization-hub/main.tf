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
