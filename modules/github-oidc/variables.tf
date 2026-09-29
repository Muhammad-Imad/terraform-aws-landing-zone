variable "github_org" {
  description = "GitHub organization or user that owns the landing zone repository."
  type        = string
}

variable "github_repo" {
  description = "Name of the landing zone repository."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Environment (configured with required reviewers) whose jobs may assume the apply role."
  type        = string
  default     = "production"
}

variable "organization_id" {
  description = "AWS Organizations ID (o-...). CI roles may only assume executor roles inside this org."
  type        = string
}

variable "plan_role_name" {
  description = "Name of the CI plan role."
  type        = string
  default     = "lz-ci-plan"
}

variable "apply_role_name" {
  description = "Name of the CI apply role."
  type        = string
  default     = "lz-ci-apply"
}

variable "plan_executor_role_name" {
  description = "Read-only executor role in member accounts assumed during plans."
  type        = string
  default     = "lz-tf-plan"
}

variable "apply_executor_role_name" {
  description = "Executor role in member accounts assumed during applies."
  type        = string
  default     = "lz-tf-apply"
}

variable "state_bucket_arn" {
  description = "ARN of the Terraform state S3 bucket. Its bucket policy must also allow these CI roles if it lives in another account."
  type        = string
}

variable "lock_table_arn" {
  description = "ARN of the DynamoDB state lock table."
  type        = string
}

variable "state_kms_key_arn" {
  description = "Optional KMS key ARN used to encrypt the state bucket."
  type        = string
  default     = null
}

variable "thumbprint_list" {
  description = "TLS thumbprints for the GitHub OIDC endpoint. AWS validates GitHub via its trusted CA library, but older provider versions require a value."
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1", "1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}

variable "tags" {
  description = "Tags applied to IAM resources."
  type        = map(string)
  default     = {}
}
