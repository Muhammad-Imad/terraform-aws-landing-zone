variable "deny_leave_org" {
  description = "Attach an SCP that prevents member accounts from leaving the organization."
  type        = bool
  default     = true
}

variable "deny_root_user" {
  description = "Attach an SCP that denies all actions performed by the account root user."
  type        = bool
  default     = true
}

variable "require_imdsv2" {
  description = "Attach an SCP that requires IMDSv2 on EC2 instance launches and denies metadata access over IMDSv1."
  type        = bool
  default     = true
}

variable "region_restriction" {
  description = "Attach an SCP that denies API calls outside of the approved regions (global services are exempted)."
  type        = bool
  default     = true
}

variable "allowed_regions" {
  description = "List of AWS regions in which workloads are permitted to operate."
  type        = list(string)
  default     = ["us-east-1", "us-west-2"]
}

variable "target_ids" {
  description = "Map of friendly name => OU/account ID to which the generated SCPs are attached."
  type        = map(string)
}

variable "tags" {
  description = "Tags applied to created policies."
  type        = map(string)
  default     = {}
}
