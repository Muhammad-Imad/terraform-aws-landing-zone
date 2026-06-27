# Example configuration for the Log Archive hub.
# Copy to config.tfvars and adjust, then:
#   terraform plan  -var-file=config.tfvars
#   terraform apply -var-file=config.tfvars

home_region              = "us-east-1"
account_id               = "222222222222"
terraform_execution_role = "OrganizationAccountAccessRole"

org_id                = "o-exampleorgid"
management_account_id = "111111111111"

# CloudTrail log retention / tiering
log_retention_days         = 365
transition_to_glacier_days = 90

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "shared"
  Owner       = "platform-engineering"
}
