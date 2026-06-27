terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

###############################################################################
# Transit Gateway hub. Created in the network account and shared with the
# organization via RAM so spoke accounts can attach their VPCs. Custom route
# tables enable segmentation between environments and centralized egress.
###############################################################################

resource "aws_ec2_transit_gateway" "this" {
  description                     = "${var.name} centralized Transit Gateway"
  amazon_side_asn                 = var.amazon_side_asn
  auto_accept_shared_attachments  = var.auto_accept_shared_attachments ? "enable" : "disable"
  dns_support                     = var.enable_dns_support ? "enable" : "disable"
  default_route_table_association = var.default_route_table_association ? "enable" : "disable"
  default_route_table_propagation = var.default_route_table_propagation ? "enable" : "disable"
  vpn_ecmp_support                = "enable"

  tags = merge(var.tags, { Name = var.name })
}

# -----------------------------------------------------------------------------
# Segmentation route tables
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway_route_table" "this" {
  for_each = var.route_tables

  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(var.tags, { Name = "${var.name}-${each.value}" })
}

# -----------------------------------------------------------------------------
# Share the Transit Gateway with the organization via RAM
# -----------------------------------------------------------------------------
resource "aws_ram_resource_share" "this" {
  count = var.share_with_organization_arn != null ? 1 : 0

  name                      = "${var.name}-share"
  allow_external_principals = false
  tags                      = var.tags
}

resource "aws_ram_resource_association" "this" {
  count = var.share_with_organization_arn != null ? 1 : 0

  resource_arn       = aws_ec2_transit_gateway.this.arn
  resource_share_arn = aws_ram_resource_share.this[0].arn
}

resource "aws_ram_principal_association" "org" {
  count = var.share_with_organization_arn != null ? 1 : 0

  principal          = var.share_with_organization_arn
  resource_share_arn = aws_ram_resource_share.this[0].arn
}
