output "aggregator_arn" {
  description = "ARN of the organization AWS Config configuration aggregator."
  value       = aws_config_configuration_aggregator.org.arn
}

output "config_recorder_name" {
  description = "Name of the AWS Config configuration recorder in the audit account."
  value       = aws_config_configuration_recorder.this.name
}

output "config_role_arn" {
  description = "ARN of the IAM role used by the AWS Config recorder."
  value       = local.config_role_arn
}
