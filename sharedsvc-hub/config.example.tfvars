# Shared services hub example configuration. Copy to a *.tfvars file and adjust.

home_region              = "us-east-1"
account_id               = "555555555555"
terraform_execution_role = "OrganizationAccountAccessRole"

private_zone_name = "internal.example.com"
vpc_cidr          = "10.110.0.0/16"
az_count          = 2

ecr_repositories = [
  "platform/base-image",
  "platform/sidecar",
]

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "shared"
  Owner       = "platform-team"
}

# Network hub TGW in this region (network-hub output transit_gateway_ids).
transit_gateway_id = "tgw-0abc1234567890def"

# GitHub OIDC CI roles for the landing zone pipeline.
github_org               = "acme"
github_repo              = "terraform-aws-landing-zone"
github_apply_environment = "production"
organization_id          = "o-exampleorgid"
state_bucket_arn         = "arn:aws:s3:::acme-tf-state-111111111111"
lock_table_arn           = "arn:aws:dynamodb:us-east-1:111111111111:table/acme-tf-locks"
