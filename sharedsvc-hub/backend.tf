# Remote state for the shared services hub.
#
# This uses partial backend configuration. Supply the concrete values at init
# time, e.g.:
#
#   terraform init \
#     -backend-config="bucket=acme-tf-state-111111111111" \
#     -backend-config="key=sharedsvc-hub/terraform.tfstate" \
#     -backend-config="region=us-east-1" \
#     -backend-config="dynamodb_table=acme-tf-locks" \
#     -backend-config="encrypt=true"
#
# Example backend-config values (placeholders only):
#   bucket         = "acme-tf-state-111111111111"
#   key            = "sharedsvc-hub/terraform.tfstate"
#   region         = "us-east-1"
#   dynamodb_table = "acme-tf-locks"
#   encrypt        = true
terraform {
  backend "s3" {}
}
