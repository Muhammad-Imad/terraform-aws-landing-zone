variable "aggregator_name" {
  description = "Name of the organization AWS Config configuration aggregator."
  type        = string
  default     = "org-config-aggregator"
}

variable "all_regions" {
  description = "Whether the organization aggregator and recorder cover all regions."
  type        = bool
  default     = true
}

variable "s3_bucket_name" {
  description = "Name of the central AWS Config S3 bucket (assumed to live in the log archive account)."
  type        = string
}

variable "include_global_resource_types" {
  description = "Whether the configuration recorder records global (IAM) resource types."
  type        = bool
  default     = true
}

variable "config_role_arn" {
  description = "Optional pre-existing IAM role ARN for the AWS Config recorder. If null, a role is created by this module."
  type        = string
  default     = null
}

variable "organization_account_role_arn" {
  description = "Optional pre-existing IAM role ARN for the organization aggregator to assume across the org. If null, a role is created by this module."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to taggable resources."
  type        = map(string)
  default     = {}
}
