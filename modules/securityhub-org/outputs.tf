output "securityhub_account_id" {
  description = "The AWS account ID for which Security Hub is enabled (the delegated administrator)."
  value       = aws_securityhub_account.this.id
}

output "finding_aggregator_arn" {
  description = "ARN of the cross-region Security Hub finding aggregator, or null if disabled."
  value       = var.enable_finding_aggregator ? aws_securityhub_finding_aggregator.this[0].arn : null
}
