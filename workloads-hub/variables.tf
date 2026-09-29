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
    ID of the Transit Gateway (in this account's region) shared from the
    network account via RAM. Required: the spoke has no IGW/NAT of its own, so
    the TGW is its only path to the internet, other spokes and other regions.
    Take it from the network hub's `transit_gateway_ids` output.
  EOT
  type        = string

  validation {
    condition     = can(regex("^tgw-[0-9a-f]+$", var.transit_gateway_id))
    error_message = "transit_gateway_id must be a Transit Gateway ID (tgw-...)."
  }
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
