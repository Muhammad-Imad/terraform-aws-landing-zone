variable "home_region" {
  description = "Region in which IAM Identity Center is administered (the management account home region)."
  type        = string
  default     = "us-east-1"
}

variable "tags" {
  description = "Default tags applied to all taggable resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}

variable "permission_sets" {
  description = <<-EOT
    Permission sets to create in IAM Identity Center, keyed by name. Each may
    attach AWS managed policies (by ARN), an inline policy (JSON), and/or a
    permissions boundary.
  EOT
  type = map(object({
    description          = optional(string, "Managed by Terraform")
    session_duration     = optional(string, "PT1H")
    managed_policy_arns  = optional(list(string), [])
    inline_policy        = optional(string, null)
    permissions_boundary = optional(string, null)
  }))
  default = {
    AdministratorAccess = {
      description         = "Full administrative access. Reserve for platform admins."
      session_duration    = "PT1H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
    PowerUserAccess = {
      description         = "Power user access without IAM/Organizations management."
      session_duration    = "PT4H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
    }
    ReadOnlyAccess = {
      description         = "Read-only access across services for auditors and on-call viewers."
      session_duration    = "PT8H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
    Billing = {
      description         = "Billing and cost management access for the finance function."
      session_duration    = "PT2H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/job-function/Billing"]
    }
  }
}

variable "assignments" {
  description = <<-EOT
    Account assignments mapping an Identity Store principal (group or user) and
    a permission set to a target account. Keyed by a friendly name.

    Expected shape per entry:
      {
        account_id     = "666666666666"
        permission_set = "ReadOnlyAccess"                       # must match a key in var.permission_sets
        principal_id   = "11111111-2222-3333-4444-555555555555" # Identity Store group/user GUID
        principal_type = "GROUP"                                # GROUP (default) or USER
      }

    Principal IDs are environment-specific (they come from your identity
    source / SCIM), so this defaults to empty. Populate via config.tfvars.
  EOT
  type = map(object({
    account_id     = string
    permission_set = string
    principal_id   = string
    principal_type = optional(string, "GROUP")
  }))
  default = {}
}
