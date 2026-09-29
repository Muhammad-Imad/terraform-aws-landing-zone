###############################################################################
# Regional network hub
#
# One instance of this module is deployed per enabled region. It creates:
#   - A Transit Gateway shared with the organization via RAM, with two
#     route tables:
#       * spokes     - associated with every spoke attachment. Its only route
#                      is 0.0.0.0/0 -> inspection VPC, so ALL spoke traffic
#                      (east-west, egress and inter-region) is inspected.
#       * inspection - associated with the inspection VPC attachment. Spoke
#                      routes are propagated here, plus static routes to
#                      remote regions via TGW peering.
#   - A combined inspection + egress VPC with three subnet tiers per AZ:
#       tgw -> firewall endpoint -> NAT gateway -> internet gateway
#     AWS Network Firewall sits between the TGW and the NAT gateways, so the
#     same firewall inspects east-west and north-south traffic.
#   - VPC flow logs for the inspection VPC.
#
# Traffic flows:
#   spoke -> internet : spokes RT -> tgw subnet -> firewall -> NAT -> IGW
#   internet -> spoke : IGW -> NAT -> firewall -> TGW -> inspection RT -> spoke
#   spoke <-> spoke   : spokes RT -> tgw subnet -> firewall -> TGW -> inspection RT -> spoke
###############################################################################

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Deterministic subnet layout carved from the inspection VPC CIDR (/16):
  #   tgw      /28s in the first /24
  #   firewall /28s in the second /24
  #   public   /24s starting at the fifth /24
  tgw_subnet_cidrs      = [for i in range(var.az_count) : cidrsubnet(var.inspection_vpc_cidr, 12, i)]
  firewall_subnet_cidrs = [for i in range(var.az_count) : cidrsubnet(var.inspection_vpc_cidr, 12, 16 + i)]
  public_subnet_cidrs   = [for i in range(var.az_count) : cidrsubnet(var.inspection_vpc_cidr, 8, 4 + i)]

  # AZ name => firewall endpoint ID, so each AZ routes through its local endpoint.
  firewall_endpoints = {
    for state in aws_networkfirewall_firewall.this.firewall_status[0].sync_states :
    state.availability_zone => state.attachment[0].endpoint_id
  }

  # Flatten (route table x internal CIDR) pairs for the return routes.
  public_internal_routes = {
    for pair in setproduct(range(var.az_count), var.internal_cidrs) :
    "${pair[0]}-${pair[1]}" => { az_index = pair[0], cidr = pair[1] }
  }
  firewall_internal_routes = local.public_internal_routes
}

# -----------------------------------------------------------------------------
# Transit Gateway
# -----------------------------------------------------------------------------
module "transit_gateway" {
  source = "../transit-gateway"

  name                           = "${var.name}-${var.region_short}"
  amazon_side_asn                = var.amazon_side_asn
  route_tables                   = ["spokes", "inspection"]
  share_with_organization_arn    = var.organization_arn
  auto_accept_shared_attachments = true
  enable_dns_support             = true

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Inspection + egress VPC
# -----------------------------------------------------------------------------
resource "aws_vpc" "inspection" {
  cidr_block           = var.inspection_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.name}-${var.region_short}-inspection" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.inspection.id

  tags = { Name = "${var.name}-${var.region_short}-igw" }
}

resource "aws_subnet" "tgw" {
  count = var.az_count

  vpc_id            = aws_vpc.inspection.id
  cidr_block        = local.tgw_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "${var.name}-${var.region_short}-tgw-${local.azs[count.index]}"
    Tier = "tgw"
  }
}

resource "aws_subnet" "firewall" {
  count = var.az_count

  vpc_id            = aws_vpc.inspection.id
  cidr_block        = local.firewall_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "${var.name}-${var.region_short}-firewall-${local.azs[count.index]}"
    Tier = "firewall"
  }
}

resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id            = aws_vpc.inspection.id
  cidr_block        = local.public_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  # Only NAT gateways live here; nothing is launched with a public IP.
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name}-${var.region_short}-public-${local.azs[count.index]}"
    Tier = "public"
  }
}

# -----------------------------------------------------------------------------
# NAT gateways (one per AZ so an AZ failure does not break egress elsewhere)
# -----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count = var.az_count

  domain = "vpc"

  tags = { Name = "${var.name}-${var.region_short}-nat-${local.azs[count.index]}" }
}

resource "aws_nat_gateway" "this" {
  count = var.az_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = { Name = "${var.name}-${var.region_short}-nat-${local.azs[count.index]}" }

  depends_on = [aws_internet_gateway.this]
}

# -----------------------------------------------------------------------------
# Route tables (one per AZ per tier, so traffic stays AZ-local)
# -----------------------------------------------------------------------------

# tgw subnets: everything arriving from the TGW goes to the local firewall endpoint.
resource "aws_route_table" "tgw" {
  count = var.az_count

  vpc_id = aws_vpc.inspection.id
  tags   = { Name = "${var.name}-${var.region_short}-tgw-${local.azs[count.index]}" }
}

resource "aws_route" "tgw_to_firewall" {
  count = var.az_count

  route_table_id         = aws_route_table.tgw[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = local.firewall_endpoints[local.azs[count.index]]
}

resource "aws_route_table_association" "tgw" {
  count = var.az_count

  subnet_id      = aws_subnet.tgw[count.index].id
  route_table_id = aws_route_table.tgw[count.index].id
}

# firewall subnets: internal destinations go back to the TGW, the rest to NAT.
resource "aws_route_table" "firewall" {
  count = var.az_count

  vpc_id = aws_vpc.inspection.id
  tags   = { Name = "${var.name}-${var.region_short}-firewall-${local.azs[count.index]}" }
}

resource "aws_route" "firewall_to_nat" {
  count = var.az_count

  route_table_id         = aws_route_table.firewall[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[count.index].id
}

resource "aws_route" "firewall_to_tgw" {
  for_each = local.firewall_internal_routes

  route_table_id         = aws_route_table.firewall[each.value.az_index].id
  destination_cidr_block = each.value.cidr
  transit_gateway_id     = module.transit_gateway.transit_gateway_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.inspection]
}

resource "aws_route_table_association" "firewall" {
  count = var.az_count

  subnet_id      = aws_subnet.firewall[count.index].id
  route_table_id = aws_route_table.firewall[count.index].id
}

# public subnets: internet via IGW; return traffic to internal ranges goes back
# through the local firewall endpoint so both directions are inspected.
resource "aws_route_table" "public" {
  count = var.az_count

  vpc_id = aws_vpc.inspection.id
  tags   = { Name = "${var.name}-${var.region_short}-public-${local.azs[count.index]}" }
}

resource "aws_route" "public_to_igw" {
  count = var.az_count

  route_table_id         = aws_route_table.public[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route" "public_to_firewall" {
  for_each = local.public_internal_routes

  route_table_id         = aws_route_table.public[each.value.az_index].id
  destination_cidr_block = each.value.cidr
  vpc_endpoint_id        = local.firewall_endpoints[local.azs[each.value.az_index]]
}

resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public[count.index].id
}

# -----------------------------------------------------------------------------
# TGW attachment + TGW routing
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway_vpc_attachment" "inspection" {
  transit_gateway_id = module.transit_gateway.transit_gateway_id
  vpc_id             = aws_vpc.inspection.id
  subnet_ids         = aws_subnet.tgw[*].id

  # Appliance mode keeps both directions of a flow on the same AZ's firewall
  # endpoint. Without it, stateful inspection breaks for cross-AZ flows.
  appliance_mode_support = "enable"

  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = { Name = "${var.name}-${var.region_short}-inspection" }
}

resource "aws_ec2_transit_gateway_route_table_association" "inspection" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.inspection.id
  transit_gateway_route_table_id = module.transit_gateway.route_table_ids["inspection"]
}

# Every spoke is sent to the inspection VPC first.
resource "aws_ec2_transit_gateway_route" "spokes_default" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.inspection.id
  transit_gateway_route_table_id = module.transit_gateway.route_table_ids["spokes"]
}

# Spoke attachments are created in the spoke accounts and auto-accepted. The
# network account then associates them with the spokes RT and propagates their
# CIDRs into the inspection RT so post-inspection traffic can reach them.
resource "aws_ec2_transit_gateway_route_table_association" "spokes" {
  for_each = var.spoke_attachments

  transit_gateway_attachment_id  = each.value
  transit_gateway_route_table_id = module.transit_gateway.route_table_ids["spokes"]
}

resource "aws_ec2_transit_gateway_route_table_propagation" "spokes" {
  for_each = var.spoke_attachments

  transit_gateway_attachment_id  = each.value
  transit_gateway_route_table_id = module.transit_gateway.route_table_ids["inspection"]
}

# -----------------------------------------------------------------------------
# VPC flow logs -> CloudWatch Logs
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "flow_logs_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "flow_logs_permissions" {
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow_logs.arn}:*"]
  }
}

# tfsec:ignore:aws-cloudwatch-log-group-customer-key flow logs use the default service encryption
resource "aws_cloudwatch_log_group" "flow_logs" {
  name              = "/aws/vpc/${var.name}-${var.region_short}-inspection/flow-logs"
  retention_in_days = var.log_retention_days
}

resource "aws_iam_role" "flow_logs" {
  name               = "${var.name}-${var.region_short}-inspection-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume.json
}

resource "aws_iam_role_policy" "flow_logs" {
  name   = "flow-logs-delivery"
  role   = aws_iam_role.flow_logs.id
  policy = data.aws_iam_policy_document.flow_logs_permissions.json
}

resource "aws_flow_log" "inspection" {
  vpc_id          = aws_vpc.inspection.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
}
