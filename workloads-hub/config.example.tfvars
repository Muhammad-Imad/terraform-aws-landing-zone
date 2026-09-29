home_region              = "us-east-1"
account_id               = "666666666666"
terraform_execution_role = "OrganizationAccountAccessRole"

vpc_cidr = "10.20.0.0/16"
az_count = 2

# ID of the Transit Gateway shared from the network account via AWS RAM
# (network-hub output `transit_gateway_ids["us-east-1"]`). Required: all
# egress from this spoke is centralized and inspected in the network account.
transit_gateway_id = "tgw-0abc1234567890def"

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "prod"
  Owner       = "application-team"
}
