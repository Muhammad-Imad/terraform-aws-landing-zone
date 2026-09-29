output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC identity provider."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "plan_role_arn" {
  description = "Role ARN for the CI plan job (set as the AWS_PLAN_ROLE_ARN repository variable)."
  value       = aws_iam_role.ci["plan"].arn
}

output "apply_role_arn" {
  description = "Role ARN for the CI apply job (set as the AWS_APPLY_ROLE_ARN environment variable)."
  value       = aws_iam_role.ci["apply"].arn
}
