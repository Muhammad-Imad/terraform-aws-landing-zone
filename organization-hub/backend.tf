terraform {
  # Remote state for the organization-hub. Backend configuration is supplied
  # at init time (partial configuration) so the same code can target different
  # state buckets per environment, e.g.:
  #
  #   terraform init \
  #     -backend-config="bucket=acme-tf-state-111111111111" \
  #     -backend-config="key=organization-hub/terraform.tfstate" \
  #     -backend-config="region=us-east-1" \
  #     -backend-config="dynamodb_table=acme-tf-locks" \
  #     -backend-config="encrypt=true"
  #
  # The state bucket and lock table live in the management account
  # (111111111111). Both must already exist before the first init.
  backend "s3" {}
}
