output "cloudtrail_bucket_name" {
  description = "Name of the centralized CloudTrail S3 bucket."
  value       = module.org_cloudtrail.cloudtrail_bucket_name
}

output "cloudtrail_bucket_arn" {
  description = "ARN of the centralized CloudTrail S3 bucket."
  value       = module.org_cloudtrail.cloudtrail_bucket_arn
}

output "cloudtrail_kms_key_arn" {
  description = "ARN of the KMS CMK encrypting CloudTrail logs."
  value       = module.org_cloudtrail.kms_key_arn
}

output "access_log_bucket_name" {
  description = "Name of the S3 server access logging bucket."
  value       = module.org_cloudtrail.access_log_bucket_name
}
