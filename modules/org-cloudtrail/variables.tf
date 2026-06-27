variable "org_id" {
  description = "AWS Organizations ID (e.g. o-xxxxxxxxxx). Used to scope the CloudTrail bucket policy to the organization."
  type        = string
}

variable "management_account_id" {
  description = "Account ID of the organization management (or delegated admin) account from which the organization trail is created."
  type        = string
}

variable "kms_key_deletion_window_days" {
  description = "Waiting period, in days, before the KMS CMK is deleted after destruction."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_key_deletion_window_days >= 7 && var.kms_key_deletion_window_days <= 30
    error_message = "kms_key_deletion_window_days must be between 7 and 30."
  }
}

variable "log_retention_days" {
  description = "Number of days to retain CloudTrail log objects before expiration."
  type        = number
  default     = 365
}

variable "transition_to_glacier_days" {
  description = "Number of days after which CloudTrail log objects transition to GLACIER storage."
  type        = number
  default     = 90
}

variable "create_org_trail" {
  description = "Whether to create the organization CloudTrail. Set to true only in the management or delegated-admin account; keep false when this module is used solely to provision the log-archive S3 bucket and KMS CMK."
  type        = bool
  default     = false
}

variable "trail_name" {
  description = "Name of the organization CloudTrail (used only when create_org_trail is true)."
  type        = string
  default     = "org-trail"
}

variable "enable_log_file_validation" {
  description = "Enable CloudTrail log file integrity validation."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to all resources created by this module."
  type        = map(string)
  default     = {}
}
