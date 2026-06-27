output "transit_gateway_id" {
  description = "The centralized Transit Gateway ID."
  value       = module.transit_gateway.transit_gateway_id
}

output "transit_gateway_arn" {
  description = "The centralized Transit Gateway ARN."
  value       = module.transit_gateway.transit_gateway_arn
}

output "egress_vpc_id" {
  description = "ID of the centralized egress / inspection VPC."
  value       = aws_vpc.egress.id
}

output "public_subnet_ids" {
  description = "IDs of the public (NAT) subnets in the egress VPC."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets in the egress VPC."
  value       = aws_subnet.private[*].id
}

output "nat_gateway_ids" {
  description = "IDs of the per-AZ NAT gateways."
  value       = aws_nat_gateway.this[*].id
}
