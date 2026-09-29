output "private_hosted_zone_id" {
  description = "ID of the internal Route53 private hosted zone."
  value       = aws_route53_zone.internal.zone_id
}

output "vpc_id" {
  description = "ID of the shared services VPC."
  value       = aws_vpc.shared.id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets in the shared services VPC."
  value       = aws_subnet.private[*].id
}

output "ecr_repository_urls" {
  description = "Map of ECR repository name => repository URL."
  value       = { for k, repo in aws_ecr_repository.this : k => repo.repository_url }
}

output "tgw_attachment_id" {
  description = "TGW attachment ID (add it to the network hub's spoke_attachments), or null."
  value       = try(aws_ec2_transit_gateway_vpc_attachment.this[0].id, null)
}

output "ci_plan_role_arn" {
  description = "GitHub OIDC plan role ARN (repository variable AWS_PLAN_ROLE_ARN)."
  value       = try(module.github_oidc[0].plan_role_arn, null)
}

output "ci_apply_role_arn" {
  description = "GitHub OIDC apply role ARN (environment variable AWS_APPLY_ROLE_ARN)."
  value       = try(module.github_oidc[0].apply_role_arn, null)
}
