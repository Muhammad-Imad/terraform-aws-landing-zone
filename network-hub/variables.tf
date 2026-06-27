variable "home_region" {
  description = "AWS region in which the network hub resources are deployed."
  type        = string
  default     = "us-east-1"
}

variable "account_id" {
  description = "AWS account ID of the network member account."
  type        = string
  default     = "444444444444"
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

variable "egress_vpc_cidr" {
  description = "CIDR block for the centralized egress / inspection VPC."
  type        = string
  default     = "10.100.0.0/16"
}

variable "tgw_name" {
  description = "Name prefix for the Transit Gateway."
  type        = string
  default     = "acme-tgw"
}

variable "organization_arn" {
  description = "AWS Organizations ARN used to share the Transit Gateway via RAM."
  type        = string
  default     = "arn:aws:organizations::111111111111:organization/o-exampleorgid"
}

variable "az_count" {
  description = "Number of Availability Zones to spread the egress VPC across."
  type        = number
  default     = 2
}
