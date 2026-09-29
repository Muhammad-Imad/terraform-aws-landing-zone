output "vpc_id" {
  description = "The application VPC ID."
  value       = aws_vpc.this.id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "tgw_attachment_id" {
  description = "TGW attachment ID. Add it to the network hub's regions.<slot>.spoke_attachments."
  value       = aws_ec2_transit_gateway_vpc_attachment.this.id
}

output "baseline_ebs_encryption_enabled" {
  description = "Whether account-wide default EBS encryption is enabled by the baseline."
  value       = module.account_baseline.default_ebs_encryption_enabled
}
