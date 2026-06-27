terraform {
  # Remote state for the workloads hub. Provide values via `-backend-config`
  # flags or a backend config file at init time, e.g.:
  #
  #   terraform init \
  #     -backend-config="bucket=acme-tf-state-111111111111" \
  #     -backend-config="key=workloads-hub/terraform.tfstate" \
  #     -backend-config="region=us-east-1" \
  #     -backend-config="dynamodb_table=acme-tf-locks" \
  #     -backend-config="encrypt=true"
  backend "s3" {}
}
