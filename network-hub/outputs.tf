locals {
  regional_hubs = merge(
    { for m in module.region_primary : var.regions.primary.region => m },
    { for m in module.region_secondary : var.regions.secondary.region => m },
    { for m in module.region_tertiary : var.regions.tertiary.region => m },
  )
}

output "transit_gateway_ids" {
  description = "Transit Gateway ID per enabled region. Spokes attach to the one in their region."
  value       = { for region, hub in local.regional_hubs : region => hub.transit_gateway_id }
}

output "tgw_route_table_ids" {
  description = "TGW route table IDs (spokes, inspection) per enabled region."
  value       = { for region, hub in local.regional_hubs : region => hub.route_table_ids }
}

output "inspection_vpc_ids" {
  description = "Inspection + egress VPC ID per enabled region."
  value       = { for region, hub in local.regional_hubs : region => hub.inspection_vpc_id }
}

output "firewall_arns" {
  description = "Network Firewall ARN per enabled region."
  value       = { for region, hub in local.regional_hubs : region => hub.firewall_arn }
}

output "nat_public_ips" {
  description = "Centralized egress public IPs per enabled region."
  value       = { for region, hub in local.regional_hubs : region => hub.nat_public_ips }
}
