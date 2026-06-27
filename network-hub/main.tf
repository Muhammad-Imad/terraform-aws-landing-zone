###############################################################################
# Network hub
#
# Owns the centralized Transit Gateway (shared with the organization) and the
# centralized egress / inspection VPC. Spoke accounts attach their VPCs to the
# shared TGW and route internet-bound traffic through this account's NAT
# gateways for consolidated egress and inspection.
###############################################################################

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Deterministic per-AZ subnet CIDRs carved out of the egress VPC CIDR.
  # Public subnets occupy the low /20 blocks, private subnets the next ones.
  public_subnet_cidrs  = [for i in range(var.az_count) : cidrsubnet(var.egress_vpc_cidr, 4, i)]
  private_subnet_cidrs = [for i in range(var.az_count) : cidrsubnet(var.egress_vpc_cidr, 4, i + 8)]
}

# -----------------------------------------------------------------------------
# Egress / inspection VPC
# -----------------------------------------------------------------------------
resource "aws_vpc" "egress" {
  cidr_block           = var.egress_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.tgw_name}-egress" }
}

resource "aws_internet_gateway" "egress" {
  vpc_id = aws_vpc.egress.id

  tags = { Name = "${var.tgw_name}-egress-igw" }
}

resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id            = aws_vpc.egress.id
  cidr_block        = local.public_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  # Egress NAT lives here; instances are not launched into these subnets, so
  # public IP auto-assignment stays off.
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.tgw_name}-egress-public-${local.azs[count.index]}"
    Tier = "public"
  }
}

resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.egress.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "${var.tgw_name}-egress-private-${local.azs[count.index]}"
    Tier = "private"
  }
}

# -----------------------------------------------------------------------------
# NAT gateways (one per AZ for resilience)
# -----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count = var.az_count

  domain = "vpc"

  tags = { Name = "${var.tgw_name}-nat-${local.azs[count.index]}" }
}

resource "aws_nat_gateway" "this" {
  count = var.az_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = { Name = "${var.tgw_name}-nat-${local.azs[count.index]}" }

  depends_on = [aws_internet_gateway.egress]
}

# -----------------------------------------------------------------------------
# Route tables
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.egress.id

  tags = { Name = "${var.tgw_name}-egress-public" }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.egress.id
}

resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# One private route table per AZ so each AZ egresses through its local NAT GW.
resource "aws_route_table" "private" {
  count = var.az_count

  vpc_id = aws_vpc.egress.id

  tags = { Name = "${var.tgw_name}-egress-private-${local.azs[count.index]}" }
}

resource "aws_route" "private_nat" {
  count = var.az_count

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[count.index].id
}

resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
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
      "logs:CreateLogGroup",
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
  name              = "/aws/vpc/${var.tgw_name}-egress/flow-logs"
  retention_in_days = 365
}

resource "aws_iam_role" "flow_logs" {
  name               = "${var.tgw_name}-egress-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume.json
}

resource "aws_iam_role_policy" "flow_logs" {
  name   = "flow-logs-delivery"
  role   = aws_iam_role.flow_logs.id
  policy = data.aws_iam_policy_document.flow_logs_permissions.json
}

resource "aws_flow_log" "egress" {
  vpc_id          = aws_vpc.egress.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
}

# -----------------------------------------------------------------------------
# Centralized Transit Gateway (shared with the organization)
# -----------------------------------------------------------------------------
module "transit_gateway" {
  source = "../modules/transit-gateway"

  name                           = var.tgw_name
  route_tables                   = ["prod", "nonprod", "egress"]
  share_with_organization_arn    = var.organization_arn
  auto_accept_shared_attachments = true
  enable_dns_support             = true

  tags = var.tags
}

# Attach the egress VPC to the TGW via the private subnets.
resource "aws_ec2_transit_gateway_vpc_attachment" "egress" {
  transit_gateway_id = module.transit_gateway.transit_gateway_id
  vpc_id             = aws_vpc.egress.id
  subnet_ids         = aws_subnet.private[*].id

  # The network account owns both the TGW and this VPC, so let the default
  # association/propagation be managed explicitly via the egress route table.
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = { Name = "${var.tgw_name}-egress-attachment" }
}
