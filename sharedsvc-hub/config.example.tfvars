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
