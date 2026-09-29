###############################################################################
# Inter-region Transit Gateway peering (same account, two regions)
#
# TGW peering attachments do not support route propagation, so this module
# adds static routes on both sides:
#   - Each side's peering attachment is associated with that side's *spokes*
#     route table, so traffic arriving from the remote region is inspected by
#     the local firewall before reaching local spokes.
#   - Each side's *inspection* route table gets a static route for the remote
#     region's CIDR pointing at the peering attachment.
#
# Result: every firewall sees both directions of a cross-region flow, which
# keeps stateful inspection symmetric.
###############################################################################

resource "aws_ec2_transit_gateway_peering_attachment" "this" {
  provider = aws.requester

  transit_gateway_id      = var.requester_tgw_id
  peer_transit_gateway_id = var.accepter_tgw_id
  peer_region             = var.accepter_region

  tags = merge(var.tags, { Name = var.name })
}

resource "aws_ec2_transit_gateway_peering_attachment_accepter" "this" {
  provider = aws.accepter

  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.this.id

  tags = merge(var.tags, { Name = var.name })
}

# -----------------------------------------------------------------------------
# Requester side
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway_route_table_association" "requester" {
  provider = aws.requester

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.this.id
  transit_gateway_route_table_id = var.requester_spokes_route_table_id

  depends_on = [aws_ec2_transit_gateway_peering_attachment_accepter.this]
}

resource "aws_ec2_transit_gateway_route" "requester_to_accepter" {
  provider = aws.requester

  destination_cidr_block         = var.accepter_region_cidr
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.this.id
  transit_gateway_route_table_id = var.requester_inspection_route_table_id

  depends_on = [aws_ec2_transit_gateway_peering_attachment_accepter.this]
}

# -----------------------------------------------------------------------------
# Accepter side
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway_route_table_association" "accepter" {
  provider = aws.accepter

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.id
  transit_gateway_route_table_id = var.accepter_spokes_route_table_id
}

resource "aws_ec2_transit_gateway_route" "accepter_to_requester" {
  provider = aws.accepter

  destination_cidr_block         = var.requester_region_cidr
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.id
  transit_gateway_route_table_id = var.accepter_inspection_route_table_id
}
