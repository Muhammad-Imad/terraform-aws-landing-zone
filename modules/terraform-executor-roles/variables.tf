variable "cicd_account_id" {
  description = "Account ID hosting the GitHub OIDC CI roles (shared services)."
  type        = string
}

variable "target_ou_ids" {
  description = "OU IDs whose accounts (current and future) receive the executor roles."
  type        = list(string)
}

variable "deployment_region" {
  description = "Region the StackSet instances are deployed in (IAM is global, so one is enough)."
  type        = string
}

variable "stack_set_name" {
  description = "Name of the CloudFormation StackSet."
  type        = string
  default     = "landing-zone-terraform-executor-roles"
}

variable "plan_role_name" {
  description = "Name of the read-only executor role."
  type        = string
  default     = "lz-tf-plan"
}

variable "apply_role_name" {
  description = "Name of the apply executor role."
  type        = string
  default     = "lz-tf-apply"
}

variable "ci_plan_role_name" {
  description = "Name of the CI plan role in the CI/CD account (trusted by lz-tf-plan)."
  type        = string
  default     = "lz-ci-plan"
}

variable "ci_apply_role_name" {
  description = "Name of the CI apply role in the CI/CD account (trusted by lz-tf-apply)."
  type        = string
  default     = "lz-ci-apply"
}

variable "tags" {
  description = "Tags applied to the StackSet."
  type        = map(string)
  default     = {}
}
