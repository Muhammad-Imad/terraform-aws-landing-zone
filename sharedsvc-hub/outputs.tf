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
