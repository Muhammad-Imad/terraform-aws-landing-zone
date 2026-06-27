variable "auto_enable_organization_members" {
  description = "Controls whether GuardDuty is auto-enabled for organization member accounts. One of ALL, NEW, or NONE."
  type        = string
  default     = "ALL"

  validation {
    condition     = contains(["ALL", "NEW", "NONE"], var.auto_enable_organization_members)
    error_message = "auto_enable_organization_members must be one of ALL, NEW, or NONE."
  }
}

variable "enable_s3_protection" {
  description = "Enable GuardDuty S3 Protection (S3_DATA_EVENTS) across the organization."
  type        = bool
  default     = true
}

variable "enable_kubernetes_protection" {
  description = "Enable GuardDuty Kubernetes Protection (EKS_AUDIT_LOGS) across the organization."
  type        = bool
  default     = true
}

variable "enable_malware_protection" {
  description = "Enable GuardDuty Malware Protection (EBS_MALWARE_PROTECTION) across the organization."
  type        = bool
  default     = true
}

variable "finding_publishing_frequency" {
  description = "Frequency at which GuardDuty publishes findings. One of FIFTEEN_MINUTES, ONE_HOUR, or SIX_HOURS."
  type        = string
  default     = "FIFTEEN_MINUTES"

  validation {
    condition     = contains(["FIFTEEN_MINUTES", "ONE_HOUR", "SIX_HOURS"], var.finding_publishing_frequency)
    error_message = "finding_publishing_frequency must be one of FIFTEEN_MINUTES, ONE_HOUR, or SIX_HOURS."
  }
}

variable "tags" {
  description = "Tags to apply to taggable resources."
  type        = map(string)
  default     = {}
}
