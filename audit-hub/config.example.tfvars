# Example configuration for the Audit (delegated-administrator) hub.
# Copy to config.tfvars and adjust, then:
#   terraform plan  -var-file=config.tfvars
#   terraform apply -var-file=config.tfvars

home_region              = "us-east-1"
account_id               = "333333333333"
terraform_execution_role = "OrganizationAccountAccessRole"

org_id                = "o-exampleorgid"
management_account_id = "111111111111"

# Centralized AWS Config delivery bucket (provisioned in the Log Archive account)
config_central_bucket_name = "acme-org-config-222222222222"

# Security Hub standards to subscribe to. ARNs are region-scoped and must match
# home_region above.
securityhub_standards_arns = [
  "arn:aws:securityhub:us-east-1::standards/aws-foundational-security-best-practices/v/1.0.0",
  "arn:aws:securityhub:us-east-1::standards/cis-aws-foundations-benchmark/v/1.4.0",
]

tags = {
  ManagedBy   = "terraform"
  Project     = "landing-zone"
  Environment = "shared"
  Owner       = "security-engineering"
}
