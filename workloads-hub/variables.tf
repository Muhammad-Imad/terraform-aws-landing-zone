variable "home_region" {
  description = "Primary region for the workload account."
  type        = string
  default     = "us-east-1"
}

variable "account_id" {
  description = "The workload member account ID into which Terraform assumes a role."
  type        = string
  default     = "666666666666"
}

variable "terraform_execution_role" {
  description = "Name of the IAM role assumed in the member account for provisioning."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "vpc_cidr" {
  description = "CIDR block for the example application VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Number of Availability Zones to spread subnets across."
  type        = number
  default     = 2
}

variable "transit_gateway_id" {
  description = <<-EOT
    ID of the Transit Gateway shared from the network account via RAM. When set,
    a VPC attachment is created so this workload reaches centralized egress and
    other spokes. Leave null to skip the attachment.
  EOT
  type        = string
  default     = null
}

variable "tags" {
  description = "Default tags applied to all taggable resources."
  type        = map(string)
  default = {
    ManagedBy   = "terraform"
    Project     = "landing-zone"
    Environment = "prod"
  }
}
