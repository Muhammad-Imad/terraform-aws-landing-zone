variable "home_region" {
  description = "Primary AWS region in which to provision resources for this hub."
  type        = string
  default     = "us-east-1"
}

variable "account_id" {
  description = "AWS account ID of the Log Archive member account."
  type        = string
  default     = "222222222222"
}

variable "terraform_execution_role" {
  description = "Name of the IAM role Terraform assumes into the member account."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "org_id" {
  description = "AWS Organizations organization ID (e.g. o-exampleorgid)."
  type        = string
  default     = "o-exampleorgid"
}

variable "management_account_id" {
  description = "AWS account ID of the organization management account."
  type        = string
  default     = "111111111111"
}

variable "log_retention_days" {
  description = "Number of days CloudTrail log objects are retained before expiration."
  type        = number
  default     = 365
}

variable "transition_to_glacier_days" {
  description = "Age in days at which CloudTrail log objects transition to Glacier."
  type        = number
  default     = 90
}

variable "tags" {
  description = "Default tags applied to all resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}
