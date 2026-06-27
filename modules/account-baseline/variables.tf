variable "enable_default_ebs_encryption" {
  description = "Enable account-wide default EBS volume encryption."
  type        = bool
  default     = true
}

variable "ebs_kms_key_arn" {
  description = "Optional customer-managed KMS key ARN for default EBS encryption. If null, the AWS-managed key is used."
  type        = string
  default     = null
}

variable "enable_s3_account_public_access_block" {
  description = "Enable the account-level S3 Block Public Access settings."
  type        = bool
  default     = true
}

variable "manage_iam_password_policy" {
  description = "Manage the account IAM password policy."
  type        = bool
  default     = true
}

variable "password_policy" {
  description = "IAM password policy settings."
  type = object({
    minimum_password_length        = optional(number, 14)
    require_lowercase_characters   = optional(bool, true)
    require_uppercase_characters   = optional(bool, true)
    require_numbers                = optional(bool, true)
    require_symbols                = optional(bool, true)
    allow_users_to_change_password = optional(bool, true)
    max_password_age               = optional(number, 90)
    password_reuse_prevention      = optional(number, 24)
    hard_expiry                    = optional(bool, false)
  })
  default = {}
}
