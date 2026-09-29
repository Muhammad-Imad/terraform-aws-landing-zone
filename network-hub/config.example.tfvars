# Network hub example configuration. Copy to a *.tfvars file and adjust.

account_id               = "444444444444"
terraform_execution_role = "OrganizationAccountAccessRole"

name             = "acme-net"
organization_arn = "arn:aws:organizations::111111111111:organization/o-exampleorgid"
az_count         = 2

# Address plan: each region owns one aggregate; every VPC in that region
# (inspection, shared services, workloads) is carved out of it.
regions = {
  primary = {
    enabled             = true
    region              = "us-east-1"
    short_name          = "use1"
    amazon_side_asn     = 64512
    inspection_vpc_cidr = "10.100.0.0/16"
    region_cidr         = "10.0.0.0/9"

    # Second pass: after spokes attach, add their attachment IDs here.
    spoke_attachments = {
      # workloads-prod = "tgw-attach-0abc1234567890def"
      # sharedsvc      = "tgw-attach-0def1234567890abc"
    }
  }
  secondary = {
    enabled             = true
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

internal_cidrs = ["10.0.0.0/8"]

egress_allowed_domains = [
  ".amazonaws.com",
  ".github.com",
  ".githubusercontent.com",
  "registry.terraform.io",
]

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "shared"
  Owner       = "platform-team"
}
