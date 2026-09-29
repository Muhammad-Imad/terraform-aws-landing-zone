variable "account_id" {
  description = "AWS account ID of the network member account."
  type        = string
  default     = "444444444444"
}

variable "terraform_execution_role" {
  description = "Name of the IAM role assumed in the network account to run Terraform (lz-tf-plan in CI plans, lz-tf-apply in CI applies)."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

variable "name" {
  description = "Name prefix for all network hub resources."
  type        = string
  default     = "acme-net"
}

variable "organization_arn" {
  description = "AWS Organizations ARN used to share each Transit Gateway via RAM."
  type        = string
  default     = "arn:aws:organizations::111111111111:organization/o-exampleorgid"
}

variable "regions" {
  description = <<-EOT
    The three region slots of the network hub. Disable a slot with
    enabled = false (note: this DESTROYS that region's hub; for a temporary
    regional outage use the CI "exclude_modules" input instead).

      region              - AWS region for the slot
      short_name          - used in resource names
      amazon_side_asn     - unique private ASN per TGW
      inspection_vpc_cidr - /16 for the inspection + egress VPC
      region_cidr         - aggregate of ALL networks in this region (used for
                            inter-region static routes; must not overlap)
      spoke_attachments   - spoke TGW attachment IDs to associate/propagate
  EOT
  type = object({
    primary = object({
      enabled             = bool
      region              = string
      short_name          = string
      amazon_side_asn     = number
      inspection_vpc_cidr = string
      region_cidr         = string
      spoke_attachments   = optional(map(string), {})
    })
    secondary = object({
      enabled             = bool
      region              = string
      short_name          = string
      amazon_side_asn     = number
      inspection_vpc_cidr = string
      region_cidr         = string
      spoke_attachments   = optional(map(string), {})
    })
    tertiary = object({
      enabled             = bool
      region              = string
      short_name          = string
      amazon_side_asn     = number
      inspection_vpc_cidr = string
      region_cidr         = string
      spoke_attachments   = optional(map(string), {})
    })
  })

  default = {
    primary = {
      enabled             = true
      region              = "us-east-1"
      short_name          = "use1"
      amazon_side_asn     = 64512
      inspection_vpc_cidr = "10.100.0.0/16"
      region_cidr         = "10.0.0.0/9"
    }
    secondary = {
      enabled             = false
      region              = "eu-west-1"
      short_name          = "euw1"
      amazon_side_asn     = 64513
      inspection_vpc_cidr = "10.128.0.0/16"
      region_cidr         = "10.128.0.0/10"
    }
    tertiary = {
      enabled             = false
      region              = "ap-southeast-1"
      short_name          = "apse1"
      amazon_side_asn     = 64514
      inspection_vpc_cidr = "10.192.0.0/16"
      region_cidr         = "10.192.0.0/10"
    }
  }

  validation {
    condition     = var.regions.primary.enabled
    error_message = "The primary region slot must be enabled."
  }

  validation {
    condition = length(distinct([
      var.regions.primary.amazon_side_asn,
      var.regions.secondary.amazon_side_asn,
      var.regions.tertiary.amazon_side_asn,
    ])) == 3
    error_message = "Each region slot needs a unique amazon_side_asn."
  }
}

variable "internal_cidrs" {
  description = "All private address space used by the organization (spokes in every region)."
  type        = list(string)
  default     = ["10.0.0.0/8"]
}

variable "egress_allowed_domains" {
  description = "Domains spokes may reach over HTTP/HTTPS through the firewall."
  type        = list(string)
  default     = [".amazonaws.com", ".github.com", ".githubusercontent.com"]
}

variable "az_count" {
  description = "Number of Availability Zones per regional inspection VPC."
  type        = number
  default     = 2
}

variable "tags" {
  description = "Default tags applied to all resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "landing-zone"
  }
}
