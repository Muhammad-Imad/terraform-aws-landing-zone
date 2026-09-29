variable "home_region" {
  description = "Primary region in which the management account operates."
  type        = string
  default     = "us-east-1"
}

variable "allowed_regions" {
  description = "Regions in which member accounts are permitted to operate (enforced by the region-restriction SCP)."
  type        = list(string)
  default     = ["us-east-1", "us-west-2"]
}

variable "tags" {
  description = "Tags applied to all resources via provider default_tags and module inputs."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}

variable "organizational_units" {
  description = <<-EOT
    Organizational unit hierarchy created under the org root. Keyed by a
    friendly name; each top-level OU may declare nested child OUs. Account
    `ou` references use the top-level key or "<parent>/<child>".
  EOT
  type = map(object({
    name     = string
    children = optional(map(object({ name = string })), {})
  }))
  default = {
    security = {
      name = "Security"
    }
    infrastructure = {
      name = "Infrastructure"
    }
    workloads = {
      name = "Workloads"
      children = {
        prod = {
          name = "Prod"
        }
        nonprod = {
          name = "NonProd"
        }
      }
    }
    sandbox = {
      name = "Sandbox"
    }
    suspended = {
      name = "Suspended"
    }
  }
}

variable "accounts" {
  description = <<-EOT
    Member accounts to create under the OU hierarchy. The `ou` value references
    a key from var.organizational_units (top-level) or "<parent>/<child>" for a
    nested OU. Email addresses must be unique mailboxes owned by the org.
  EOT
  type = map(object({
    name      = string
    email     = string
    ou        = string
    role_name = optional(string, "OrganizationAccountAccessRole")
  }))
  default = {}
}

variable "enable_deny_leave_org_scp" {
  description = "Attach the deny-leave-organization SCP."
  type        = bool
  default     = true
}

variable "enable_deny_root_user_scp" {
  description = "Attach the deny-root-user SCP."
  type        = bool
  default     = true
}

variable "enable_require_imdsv2_scp" {
  description = "Attach the require-IMDSv2 SCP."
  type        = bool
  default     = true
}

variable "enable_region_restriction_scp" {
  description = "Attach the region-restriction SCP."
  type        = bool
  default     = true
}

variable "cicd_account_id" {
  description = "Account ID hosting the GitHub OIDC CI roles (the shared services account). Null skips the executor-role StackSet."
  type        = string
  default     = null
}

variable "executor_role_target_ous" {
  description = "OU keys (from organizational_units) whose accounts receive the lz-tf-plan / lz-tf-apply executor roles. Child OUs are included automatically."
  type        = list(string)
  default     = ["security", "infrastructure", "workloads"]
}
