variable "enable_default_standards" {
  description = "Whether to auto-enable the default Security Hub standards on accounts as they are onboarded."
  type        = bool
  default     = false
}

variable "auto_enable_new_accounts" {
  description = "Whether Security Hub is automatically enabled for new organization member accounts."
  type        = bool
  default     = true
}

variable "control_finding_generator" {
  description = "How Security Hub generates control findings. One of SECURITY_CONTROL or STANDARD_CONTROL."
  type        = string
  default     = "SECURITY_CONTROL"

  validation {
    condition     = contains(["SECURITY_CONTROL", "STANDARD_CONTROL"], var.control_finding_generator)
    error_message = "control_finding_generator must be one of SECURITY_CONTROL or STANDARD_CONTROL."
  }
}

variable "standards_arns" {
  description = "List of Security Hub standards ARNs to subscribe in the delegated administrator account."
  type        = list(string)
  default     = []
}

variable "enable_finding_aggregator" {
  description = "Whether to create a cross-region Security Hub finding aggregator."
  type        = bool
  default     = true
}

variable "aggregation_linking_mode" {
  description = "Finding aggregator linking mode. One of ALL_REGIONS, ALL_REGIONS_EXCEPT_SPECIFIED, or SPECIFIED_REGIONS."
  type        = string
  default     = "ALL_REGIONS"

  validation {
    condition     = contains(["ALL_REGIONS", "ALL_REGIONS_EXCEPT_SPECIFIED", "SPECIFIED_REGIONS"], var.aggregation_linking_mode)
    error_message = "aggregation_linking_mode must be one of ALL_REGIONS, ALL_REGIONS_EXCEPT_SPECIFIED, or SPECIFIED_REGIONS."
  }
}

variable "tags" {
  description = "Tags to apply to taggable resources."
  type        = map(string)
  default     = {}
}
