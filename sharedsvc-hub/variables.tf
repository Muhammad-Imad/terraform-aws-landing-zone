variable "home_region" {
  description = "AWS region in which the shared services resources are deployed."
  type        = string
  default     = "us-east-1"
}

variable "account_id" {
  description = "AWS account ID of the shared services member account."
  type        = string
  default     = "555555555555"
}

variable "terraform_execution_role" {
  description = "Name of the IAM role assumed in the member account to run Terraform."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "tags" {
  description = "Default tags applied to all resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}

variable "private_zone_name" {
  description = "DNS name for the internal Route53 private hosted zone."
  type        = string
  default     = "internal.example.com"
}

variable "vpc_cidr" {
  description = "CIDR block for the shared services VPC."
  type        = string
  default     = "10.110.0.0/16"
}

variable "ecr_repositories" {
  description = "ECR repositories to create for shared platform images."
  type        = list(string)
  default     = ["platform/base-image", "platform/sidecar"]
}

variable "az_count" {
  description = "Number of Availability Zones to spread the shared services VPC across."
  type        = number
  default     = 2
}
