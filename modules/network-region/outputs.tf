output "transit_gateway_id" {
  description = "Transit Gateway ID for this region."
  value       = module.transit_gateway.transit_gateway_id
}

output "transit_gateway_arn" {
  description = "Transit Gateway ARN for this region."
  value       = module.transit_gateway.transit_gateway_arn
}

output "route_table_ids" {
  description = "TGW route table IDs keyed by name (spokes, inspection)."
  value       = module.transit_gateway.route_table_ids
}

output "inspection_vpc_id" {
  description = "ID of the inspection + egress VPC."
  value       = aws_vpc.inspection.id
}

output "firewall_arn" {
  description = "ARN of the Network Firewall."
  value       = aws_networkfirewall_firewall.this.arn
}

output "firewall_endpoint_ids" {
  description = "Firewall endpoint IDs keyed by Availability Zone."
  value       = local.firewall_endpoints
}

output "nat_gateway_ids" {
  description = "Per-AZ NAT gateway IDs."
  value       = aws_nat_gateway.this[*].id
}

output "nat_public_ips" {
  description = "Public egress IPs (useful for third-party allowlisting)."
  value       = aws_eip.nat[*].public_ip
}
