# Network hub example configuration. Copy to a *.tfvars file and adjust.

home_region              = "us-east-1"
account_id               = "444444444444"
terraform_execution_role = "OrganizationAccountAccessRole"

egress_vpc_cidr  = "10.100.0.0/16"
tgw_name         = "acme-tgw"
organization_arn = "arn:aws:organizations::111111111111:organization/o-exampleorgid"
az_count         = 2

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "shared"
  Owner       = "platform-team"
}
