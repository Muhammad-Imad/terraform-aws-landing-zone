output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector in the delegated-administrator account."
  value       = module.guardduty_org.detector_id
}

output "securityhub_account_id" {
  description = "Security Hub account identifier in the delegated-administrator account."
  value       = module.securityhub_org.securityhub_account_id
}

output "config_aggregator_arn" {
  description = "ARN of the organization-wide AWS Config configuration aggregator."
  value       = module.aws_config_org.aggregator_arn
}
