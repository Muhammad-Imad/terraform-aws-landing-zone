home_region              = "us-east-1"
account_id               = "666666666666"
terraform_execution_role = "OrganizationAccountAccessRole"

vpc_cidr = "10.20.0.0/16"
az_count = 2

# ID of the Transit Gateway shared from the network account via AWS RAM.
# Set to null to skip the VPC attachment.
transit_gateway_id = "tgw-0abc1234567890def"

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "prod"
  Owner       = "application-team"
}
