output "vpc_id" {
  description = "The application VPC ID."
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "nat_gateway_id" {
  description = "ID of the NAT gateway."
  value       = aws_nat_gateway.this.id
}

output "baseline_ebs_encryption_enabled" {
  description = "Whether account-wide default EBS encryption is enabled by the baseline."
  value       = module.account_baseline.default_ebs_encryption_enabled
}
