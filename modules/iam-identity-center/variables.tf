variable "permission_sets" {
  description = <<-EOT
    Permission sets to create, keyed by friendly name. Each may attach AWS
    managed policies (by ARN) and/or an inline policy document (JSON).
  EOT
  type = map(object({
    description          = optional(string, "Managed by Terraform")
    session_duration     = optional(string, "PT1H")
    managed_policy_arns  = optional(list(string), [])
    inline_policy        = optional(string, null)
    permissions_boundary = optional(string, null)
  }))
  default = {}
}

variable "assignments" {
  description = <<-EOT
    Account assignments mapping a principal (group or user) + permission set to
    a target account. `principal_id` is the IAM Identity Center principal ID,
    `principal_type` is GROUP or USER.
  EOT
  type = map(object({
    account_id     = string
    permission_set = string
    principal_id   = string
    principal_type = optional(string, "GROUP")
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to permission sets."
  type        = map(string)
  default     = {}
}
