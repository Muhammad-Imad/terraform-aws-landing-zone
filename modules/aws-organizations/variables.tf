variable "aws_service_access_principals" {
  description = "AWS service principals for which to enable trusted access in the organization."
  type        = list(string)
  default = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com",
    "ram.amazonaws.com",
    "account.amazonaws.com",
    "member.org.stacksets.cloudformation.amazonaws.com",
  ]
}

variable "enabled_policy_types" {
  description = "Organization policy types to enable at the root."
  type        = list(string)
  default     = ["SERVICE_CONTROL_POLICY", "TAG_POLICY"]
}

variable "organizational_units" {
  description = <<-EOT
    Top-level organizational units to create under the org root, keyed by a
    friendly name. Each OU may declare nested child OUs.
  EOT
  type = map(object({
    name     = string
    children = optional(map(object({ name = string })), {})
  }))
  default = {}
}

variable "accounts" {
  description = <<-EOT
    Member accounts to create (or import) under a given OU. The `ou` value
    must reference a key from var.organizational_units (a parent) or
    "<parent>/<child>" for a nested OU.
  EOT
  type = map(object({
    name      = string
    email     = string
    ou        = string
    role_name = optional(string, "OrganizationAccountAccessRole")
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to created OUs and accounts."
  type        = map(string)
  default     = {}
}
