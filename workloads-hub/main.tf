###############################################################################
# Workloads hub: an example workload account baseline. Applies the secure
# account-baseline and provisions a private-only application VPC, VPC flow
# logs, and a Transit Gateway attachment. Internet egress is centralized and
# inspected in the network account; the spoke owns no IGW or NAT gateway.
###############################################################################

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # /16 split into /20s for workloads; TGW attachment subnets are /28s carved
  # from the last /20 so the ranges never overlap.
  private_subnet_cidrs = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, 4, i)]
  tgw_subnet_cidrs     = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, 12, 3840 + i)]
}

# -----------------------------------------------------------------------------
# Account baseline
# -----------------------------------------------------------------------------
module "account_baseline" {
  source = "../modules/account-baseline"

  enable_default_ebs_encryption         = true
  enable_s3_account_public_access_block = true
  manage_iam_password_policy            = true
}

# -----------------------------------------------------------------------------
# Application VPC (private only)
#
# This spoke has NO internet gateway and NO NAT gateway. All traffic that
# leaves the VPC (internet, other spokes, other regions) goes to the shared
# Transit Gateway and is inspected by the Network Firewall in the network
# account before it is NAT-ed out through the centralized egress VPC.
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "workloads-prod-vpc" }
}

resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "workloads-prod-private-${local.azs[count.index]}"
    Tier = "private"
  }
}

# Small dedicated subnets for the TGW attachment ENIs, so workload subnet
# NACLs/route changes never affect the attachment itself.
resource "aws_subnet" "tgw" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.tgw_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "workloads-prod-tgw-${local.azs[count.index]}"
    Tier = "tgw"
  }
}

# Private route table -> Transit Gateway (centralized, inspected egress)
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "workloads-prod-private-rt" }
}

resource "aws_route" "private_default_to_tgw" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.transit_gateway_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# -----------------------------------------------------------------------------
# VPC flow logs -> CloudWatch Logs
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "flow_logs" {
  name              = "/vpc/workloads-prod/flow-logs"
  retention_in_days = 90
}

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

resource "aws_iam_role" "flow_logs" {
  name               = "workloads-prod-vpc-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume.json
}

data "aws_iam_policy_document" "flow_logs" {
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow_logs.arn}:*"]
  }
}

resource "aws_iam_role_policy" "flow_logs" {
  name   = "vpc-flow-logs"
  role   = aws_iam_role.flow_logs.id
  policy = data.aws_iam_policy_document.flow_logs.json
}

resource "aws_flow_log" "this" {
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
  iam_role_arn    = aws_iam_role.flow_logs.arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.this.id

  tags = { Name = "workloads-prod-flow-logs" }
}

# -----------------------------------------------------------------------------
# Transit Gateway attachment
# The Transit Gateway is shared from the network account via AWS RAM and
# auto-accepts attachments. After this apply, add the attachment ID to the
# network hub's regions.<slot>.spoke_attachments so the network account
# associates it with the "spokes" route table (0.0.0.0/0 -> firewall) and
# propagates this VPC's CIDR into the "inspection" route table.
# -----------------------------------------------------------------------------
resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  transit_gateway_id = var.transit_gateway_id
  vpc_id             = aws_vpc.this.id
  subnet_ids         = aws_subnet.tgw[*].id

  # Association/propagation is owned by the network account (the shared TGW
  # has default association/propagation disabled), so none is set here.

  tags = { Name = "workloads-prod-tgw-attachment" }
}
