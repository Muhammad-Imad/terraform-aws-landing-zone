output "cloudtrail_bucket_name" {
  description = "Name of the S3 bucket that receives organization CloudTrail logs."
  value       = aws_s3_bucket.cloudtrail.id
}

output "cloudtrail_bucket_arn" {
  description = "ARN of the S3 bucket that receives organization CloudTrail logs."
  value       = aws_s3_bucket.cloudtrail.arn
}

output "kms_key_arn" {
  description = "ARN of the KMS CMK used to encrypt CloudTrail logs."
  value       = aws_kms_key.cloudtrail.arn
}

output "kms_key_id" {
  description = "ID of the KMS CMK used to encrypt CloudTrail logs."
  value       = aws_kms_key.cloudtrail.key_id
}

output "access_log_bucket_name" {
  description = "Name of the S3 server access-logging bucket for the trail bucket."
  value       = aws_s3_bucket.access_logs.id
}

output "trail_arn" {
  description = "ARN of the organization CloudTrail, or null when create_org_trail is false."
  value       = try(one(aws_cloudtrail.org[*].arn), null)
}
