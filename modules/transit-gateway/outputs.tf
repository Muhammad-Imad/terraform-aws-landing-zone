output "transit_gateway_id" {
  description = "The Transit Gateway ID."
  value       = aws_ec2_transit_gateway.this.id
}

output "transit_gateway_arn" {
  description = "The Transit Gateway ARN."
  value       = aws_ec2_transit_gateway.this.arn
}

output "route_table_ids" {
  description = "Map of route table friendly name => route table ID."
  value       = { for k, rt in aws_ec2_transit_gateway_route_table.this : k => rt.id }
}

output "resource_share_arn" {
  description = "ARN of the RAM resource share, or null if not shared."
  value       = try(aws_ram_resource_share.this[0].arn, null)
}
