###############################################################################
# Network hub
#
# Deploys one regional network hub (Transit Gateway + Network Firewall
# inspection/egress VPC) per enabled region slot, and a full mesh of TGW
# peerings between the enabled regions.
#
#   primary  <---->  secondary
#       \              /
#        \            /
#          tertiary
#
# See modules/network-region for the per-region traffic design and
# docs/ARCHITECTURE.md for the end-to-end flows.
###############################################################################

locals {
  enabled = { for slot, cfg in var.regions : slot => cfg.enabled }
}

# -----------------------------------------------------------------------------
# Regional hubs
# -----------------------------------------------------------------------------
module "region_primary" {
  source = "../modules/network-region"
  count  = local.enabled["primary"] ? 1 : 0

  providers = { aws = aws.primary }

  name                   = var.name
  region_short           = var.regions.primary.short_name
  amazon_side_asn        = var.regions.primary.amazon_side_asn
  inspection_vpc_cidr    = var.regions.primary.inspection_vpc_cidr
  spoke_attachments      = var.regions.primary.spoke_attachments
  organization_arn       = var.organization_arn
  internal_cidrs         = var.internal_cidrs
  egress_allowed_domains = var.egress_allowed_domains
  az_count               = var.az_count
  tags                   = var.tags
}

module "region_secondary" {
  source = "../modules/network-region"
  count  = local.enabled["secondary"] ? 1 : 0

  providers = { aws = aws.secondary }

  name                   = var.name
  region_short           = var.regions.secondary.short_name
  amazon_side_asn        = var.regions.secondary.amazon_side_asn
  inspection_vpc_cidr    = var.regions.secondary.inspection_vpc_cidr
  spoke_attachments      = var.regions.secondary.spoke_attachments
  organization_arn       = var.organization_arn
  internal_cidrs         = var.internal_cidrs
  egress_allowed_domains = var.egress_allowed_domains
  az_count               = var.az_count
  tags                   = var.tags
}

module "region_tertiary" {
  source = "../modules/network-region"
  count  = local.enabled["tertiary"] ? 1 : 0

  providers = { aws = aws.tertiary }

  name                   = var.name
  region_short           = var.regions.tertiary.short_name
  amazon_side_asn        = var.regions.tertiary.amazon_side_asn
  inspection_vpc_cidr    = var.regions.tertiary.inspection_vpc_cidr
  spoke_attachments      = var.regions.tertiary.spoke_attachments
  organization_arn       = var.organization_arn
  internal_cidrs         = var.internal_cidrs
  egress_allowed_domains = var.egress_allowed_domains
  az_count               = var.az_count
  tags                   = var.tags
}

# -----------------------------------------------------------------------------
# Inter-region TGW peering (full mesh between enabled regions)
# -----------------------------------------------------------------------------
module "peering_primary_secondary" {
  source = "../modules/tgw-peering"
  count  = local.enabled["primary"] && local.enabled["secondary"] ? 1 : 0

  providers = {
    aws.requester = aws.primary
    aws.accepter  = aws.secondary
  }

  name            = "${var.name}-${var.regions.primary.short_name}-${var.regions.secondary.short_name}"
  accepter_region = var.regions.secondary.region

  requester_tgw_id                    = module.region_primary[0].transit_gateway_id
  requester_spokes_route_table_id     = module.region_primary[0].route_table_ids["spokes"]
  requester_inspection_route_table_id = module.region_primary[0].route_table_ids["inspection"]
  requester_region_cidr               = var.regions.primary.region_cidr

  accepter_tgw_id                    = module.region_secondary[0].transit_gateway_id
  accepter_spokes_route_table_id     = module.region_secondary[0].route_table_ids["spokes"]
  accepter_inspection_route_table_id = module.region_secondary[0].route_table_ids["inspection"]
  accepter_region_cidr               = var.regions.secondary.region_cidr

  tags = var.tags
}

module "peering_primary_tertiary" {
  source = "../modules/tgw-peering"
  count  = local.enabled["primary"] && local.enabled["tertiary"] ? 1 : 0

  providers = {
    aws.requester = aws.primary
    aws.accepter  = aws.tertiary
  }

  name            = "${var.name}-${var.regions.primary.short_name}-${var.regions.tertiary.short_name}"
  accepter_region = var.regions.tertiary.region

  requester_tgw_id                    = module.region_primary[0].transit_gateway_id
  requester_spokes_route_table_id     = module.region_primary[0].route_table_ids["spokes"]
  requester_inspection_route_table_id = module.region_primary[0].route_table_ids["inspection"]
  requester_region_cidr               = var.regions.primary.region_cidr

  accepter_tgw_id                    = module.region_tertiary[0].transit_gateway_id
  accepter_spokes_route_table_id     = module.region_tertiary[0].route_table_ids["spokes"]
  accepter_inspection_route_table_id = module.region_tertiary[0].route_table_ids["inspection"]
  accepter_region_cidr               = var.regions.tertiary.region_cidr

  tags = var.tags
}

module "peering_secondary_tertiary" {
  source = "../modules/tgw-peering"
  count  = local.enabled["secondary"] && local.enabled["tertiary"] ? 1 : 0

  providers = {
    aws.requester = aws.secondary
    aws.accepter  = aws.tertiary
  }

  name            = "${var.name}-${var.regions.secondary.short_name}-${var.regions.tertiary.short_name}"
  accepter_region = var.regions.tertiary.region

  requester_tgw_id                    = module.region_secondary[0].transit_gateway_id
  requester_spokes_route_table_id     = module.region_secondary[0].route_table_ids["spokes"]
  requester_inspection_route_table_id = module.region_secondary[0].route_table_ids["inspection"]
  requester_region_cidr               = var.regions.secondary.region_cidr

  accepter_tgw_id                    = module.region_tertiary[0].transit_gateway_id
  accepter_spokes_route_table_id     = module.region_tertiary[0].route_table_ids["spokes"]
  accepter_inspection_route_table_id = module.region_tertiary[0].route_table_ids["inspection"]
  accepter_region_cidr               = var.regions.tertiary.region_cidr

  tags = var.tags
}
