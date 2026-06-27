terraform {
  # Remote state in S3 with DynamoDB state locking. Supply the configuration
  # below at init time via a backend config file or `-backend-config` flags so
  # account-specific values stay out of version control:
  #
  #   terraform init \
  #     -backend-config="bucket=acme-tf-state-111111111111" \
  #     -backend-config="key=logarchive-hub/terraform.tfstate" \
  #     -backend-config="region=us-east-1" \
  #     -backend-config="dynamodb_table=acme-tf-locks" \
  #     -backend-config="encrypt=true"
  backend "s3" {}
}
