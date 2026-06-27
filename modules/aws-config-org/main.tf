terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

##########################################################################
# AWS Config: organization aggregator plus a recorder/delivery channel for
# the audit account itself.
#
# This module is intended to run in the AWS Config delegated administrator
# (audit) account. Registration of this account as the Config delegated
# administrator is performed in the management account and is a prerequisite
# for the organization aggregator below.
#
# Member-account recorders ship their snapshots to the central S3 bucket
# (var.s3_bucket_name) which is assumed to live in the log archive account.
##########################################################################

data "aws_partition" "current" {}

locals {
  create_config_role     = var.config_role_arn == null
  create_aggregator_role = var.organization_account_role_arn == null

  config_role_arn     = local.create_config_role ? aws_iam_role.config[0].arn : var.config_role_arn
  aggregator_role_arn = local.create_aggregator_role ? aws_iam_role.aggregator[0].arn : var.organization_account_role_arn
}

# -------------------------------------------------------------------------
# IAM role for the AWS Config recorder (assumable by config.amazonaws.com).
# -------------------------------------------------------------------------
data "aws_iam_policy_document" "config_assume" {
  count = local.create_config_role ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "config" {
  count = local.create_config_role ? 1 : 0

  name               = "aws-config-recorder-role"
  assume_role_policy = data.aws_iam_policy_document.config_assume[0].json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "config_managed" {
  count = local.create_config_role ? 1 : 0

  role       = aws_iam_role.config[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWS_ConfigRole"
}

data "aws_iam_policy_document" "config_s3" {
  count = local.create_config_role ? 1 : 0

  statement {
    sid     = "AllowConfigDeliveryToCentralBucket"
    effect  = "Allow"
    actions = ["s3:PutObject"]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.s3_bucket_name}/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }

  statement {
    sid       = "AllowConfigBucketAcl"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.s3_bucket_name}"]
  }
}

resource "aws_iam_role_policy" "config_s3" {
  count = local.create_config_role ? 1 : 0

  name   = "config-s3-delivery"
  role   = aws_iam_role.config[0].id
  policy = data.aws_iam_policy_document.config_s3[0].json
}

# -------------------------------------------------------------------------
# IAM role for the organization aggregator (assumable by config.amazonaws.com).
# -------------------------------------------------------------------------
data "aws_iam_policy_document" "aggregator_assume" {
  count = local.create_aggregator_role ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "aggregator" {
  count = local.create_aggregator_role ? 1 : 0

  name               = "aws-config-org-aggregator-role"
  assume_role_policy = data.aws_iam_policy_document.aggregator_assume[0].json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "aggregator_managed" {
  count = local.create_aggregator_role ? 1 : 0

  role       = aws_iam_role.aggregator[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSConfigRoleForOrganizations"
}

# -------------------------------------------------------------------------
# Configuration recorder + delivery channel for the audit account itself.
# -------------------------------------------------------------------------
resource "aws_config_configuration_recorder" "this" {
  name     = "default"
  role_arn = local.config_role_arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = var.include_global_resource_types
  }
}

resource "aws_config_delivery_channel" "this" {
  name           = "default"
  s3_bucket_name = var.s3_bucket_name

  depends_on = [aws_config_configuration_recorder.this]
}

resource "aws_config_configuration_recorder_status" "this" {
  name       = aws_config_configuration_recorder.this.name
  is_enabled = true

  depends_on = [aws_config_delivery_channel.this]
}

# -------------------------------------------------------------------------
# Organization-wide configuration aggregator.
# -------------------------------------------------------------------------
resource "aws_config_configuration_aggregator" "org" {
  name = var.aggregator_name

  organization_aggregation_source {
    all_regions = var.all_regions
    role_arn    = local.aggregator_role_arn
  }

  tags = var.tags

  depends_on = [aws_iam_role_policy_attachment.aggregator_managed]
}
