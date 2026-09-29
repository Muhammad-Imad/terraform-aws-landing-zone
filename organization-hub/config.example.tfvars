###############################################################################
# Example configuration for the organization-hub.
#
# Copy to a private *.tfvars (git-ignored) and adjust. Replace the example.com
# mailboxes with real, uniquely-addressable mailboxes owned by your org. The
# account IDs shown elsewhere in this repo (111111111111, etc.) are
# placeholders; account IDs here are assigned by AWS at creation time.
###############################################################################

home_region     = "us-east-1"
allowed_regions = ["us-east-1", "us-west-2"]

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Owner       = "platform-engineering"
  CostCenter  = "shared-infra"
  Environment = "organization"
}

# OU hierarchy. Matches the module defaults; shown here for clarity.
organizational_units = {
  security = {
    name = "Security"
  }
  infrastructure = {
    name = "Infrastructure"
  }
  workloads = {
    name = "Workloads"
    children = {
      prod    = { name = "Prod" }
      nonprod = { name = "NonProd" }
    }
  }
  sandbox = {
    name = "Sandbox"
  }
  suspended = {
    name = "Suspended"
  }
}

# Member accounts. The `ou` key references the OU hierarchy above; nested OUs
# use "<parent>/<child>" (e.g. "workloads/prod").
accounts = {
  audit = {
    name  = "acme-audit"
    email = "aws-audit@example.com"
    ou    = "security"
  }
  logarchive = {
    name  = "acme-log-archive"
    email = "aws-logarchive@example.com"
    ou    = "security"
  }
  network = {
    name  = "acme-network"
    email = "aws-network@example.com"
    ou    = "infrastructure"
  }
  sharedsvc = {
    name  = "acme-shared-services"
    email = "aws-sharedsvc@example.com"
    ou    = "infrastructure"
  }
  identity = {
    name  = "acme-identity"
    email = "aws-identity@example.com"
    ou    = "infrastructure"
  }
  workload_prod = {
    name  = "acme-workload-prod"
    email = "aws-workload-prod@example.com"
    ou    = "workloads/prod"
  }
  workload_nonprod = {
    name  = "acme-workload-nonprod"
    email = "aws-workload-nonprod@example.com"
    ou    = "workloads/nonprod"
  }
}

# Guardrail toggles (all default to true).
enable_deny_leave_org_scp     = true
enable_deny_root_user_scp     = true
enable_require_imdsv2_scp     = true
enable_region_restriction_scp = true

# Account hosting the GitHub OIDC CI roles (shared services). Enables the
# StackSet that creates lz-tf-plan / lz-tf-apply in every member account.
cicd_account_id          = "555555555555"
executor_role_target_ous = ["security", "infrastructure", "workloads"]
