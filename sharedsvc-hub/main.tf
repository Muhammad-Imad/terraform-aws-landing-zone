###############################################################################
# Shared services hub
#
# Hosts cross-account shared platform services:
#   - An internal Route53 private hosted zone for service discovery.
#   - A private shared-services VPC the zone is associated with.
#   - ECR repositories for golden/base container images, KMS-encrypted with
#     immutable tags and scan-on-push.
#   - The GitHub Actions OIDC provider and CI roles for the landing zone
#     pipeline (this account is the single CI/CD entry point into AWS).
#   - An optional TGW attachment so shared services reach the other spokes
#     and centralized, inspected egress.
###############################################################################

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs                  = slice(data.aws_availability_zones.available.names, 0, var.az_count)
  private_subnet_cidrs = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, 4, i)]
  tgw_subnet_cidrs     = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, 12, 3840 + i)]
}

# -----------------------------------------------------------------------------
# Shared services VPC (private only)
# -----------------------------------------------------------------------------
resource "aws_vpc" "shared" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "acme-sharedsvc" }
}

resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.shared.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "acme-sharedsvc-private-${local.azs[count.index]}"
    Tier = "private"
  }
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
  name              = "/aws/vpc/acme-sharedsvc/flow-logs"
  retention_in_days = 365
}

resource "aws_iam_role" "flow_logs" {
  name               = "acme-sharedsvc-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume.json
}

resource "aws_iam_role_policy" "flow_logs" {
  name   = "flow-logs-delivery"
  role   = aws_iam_role.flow_logs.id
  policy = data.aws_iam_policy_document.flow_logs_permissions.json
}

resource "aws_flow_log" "shared" {
  vpc_id          = aws_vpc.shared.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn
}

# -----------------------------------------------------------------------------
# Route53 private hosted zone
# -----------------------------------------------------------------------------
resource "aws_route53_zone" "internal" {
  name = var.private_zone_name

  vpc {
    vpc_id = aws_vpc.shared.id
  }

  # When spoke account VPCs need to resolve this zone, create a
  # aws_route53_vpc_association_authorization here and a matching
  # aws_route53_zone_association in the spoke account (cross-account).
  lifecycle {
    ignore_changes = [vpc]
  }

  tags = { Name = var.private_zone_name }
}

# -----------------------------------------------------------------------------
# ECR repositories for shared platform images
# -----------------------------------------------------------------------------
resource "aws_kms_key" "ecr" {
  description             = "CMK for shared services ECR repositories"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = { Name = "acme-sharedsvc-ecr" }
}

resource "aws_kms_alias" "ecr" {
  name          = "alias/acme-sharedsvc-ecr"
  target_key_id = aws_kms_key.ecr.key_id
}

resource "aws_ecr_repository" "this" {
  for_each = toset(var.ecr_repositories)

  name                 = each.value
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = aws_kms_key.ecr.arn
  }

  tags = { Name = each.value }
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images older than 14 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 14
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the most recent 30 tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["v", "release", "latest"]
          countType     = "imageCountMoreThan"
          countNumber   = 30
        }
        action = { type = "expire" }
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# Transit Gateway connectivity (optional)
# -----------------------------------------------------------------------------
resource "aws_subnet" "tgw" {
  count = var.transit_gateway_id != null ? var.az_count : 0

  vpc_id            = aws_vpc.shared.id
  cidr_block        = local.tgw_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name = "acme-sharedsvc-tgw-${local.azs[count.index]}"
    Tier = "tgw"
  }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  count = var.transit_gateway_id != null ? 1 : 0

  transit_gateway_id = var.transit_gateway_id
  vpc_id             = aws_vpc.shared.id
  subnet_ids         = aws_subnet.tgw[*].id

  tags = { Name = "acme-sharedsvc-tgw-attachment" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.shared.id

  tags = { Name = "acme-sharedsvc-private-rt" }
}

resource "aws_route" "private_default_to_tgw" {
  count = var.transit_gateway_id != null ? 1 : 0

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
# GitHub Actions OIDC + CI roles for the landing zone pipeline
# -----------------------------------------------------------------------------
module "github_oidc" {
  source = "../modules/github-oidc"
  count  = var.github_repo != null ? 1 : 0

  github_org        = var.github_org
  github_repo       = var.github_repo
  apply_environment = var.github_apply_environment
  organization_id   = var.organization_id
  state_bucket_arn  = var.state_bucket_arn
  lock_table_arn    = var.lock_table_arn

  tags = var.tags
}
