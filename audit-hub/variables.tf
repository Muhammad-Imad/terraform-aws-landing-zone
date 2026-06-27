variable "home_region" {
  description = "Primary AWS region in which to provision resources for this hub."
  type        = string
  default     = "us-east-1"
}

variable "account_id" {
  description = "AWS account ID of the Audit (delegated-administrator) member account."
  type        = string
  default     = "333333333333"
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

variable "config_central_bucket_name" {
  description = "Name of the centralized AWS Config delivery bucket (lives in the Log Archive account)."
  type        = string
  default     = "acme-org-config-222222222222"
}

variable "securityhub_standards_arns" {
  description = <<-EOT
    Security Hub standards subscriptions to enable. Defaults to an empty list
    so that operators opt in explicitly; populate with standards ARNs for the
    home region, for example:
      arn:aws:securityhub:us-east-1::standards/aws-foundational-security-best-practices/v/1.0.0
      arn:aws:securityhub:us-east-1::standards/cis-aws-foundations-benchmark/v/1.4.0
    Region-scoped ARNs must match var.home_region.
  EOT
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Default tags applied to all resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}
