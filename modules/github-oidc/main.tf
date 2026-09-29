###############################################################################
# GitHub Actions OIDC -> AWS (keyless CI/CD)
#
# Deployed once, in the CI/CD (shared services) account. Creates the GitHub
# OIDC identity provider and two CI roles with deliberately different trust:
#
#   lz-ci-plan  - assumable only by pull_request workflows of the repo.
#                 Can read state, take the state lock, and assume the
#                 read-only lz-tf-plan role in member accounts.
#   lz-ci-apply - assumable only by jobs running in the protected GitHub
#                 Environment (required reviewers). Can write state and assume
#                 the lz-tf-apply role in member accounts.
#
# A PR from a branch therefore can never obtain apply credentials, even if the
# workflow file is modified in that PR.
#
# Flow: GitHub OIDC token -> lz-ci-* (this account)
#       -> Terraform backend uses these credentials for state
#       -> Terraform provider assume_role -> lz-tf-* (member account)
###############################################################################

data "aws_partition" "current" {}

locals {
  oidc_host = "token.actions.githubusercontent.com"
  repo      = "${var.github_org}/${var.github_repo}"

  roles = {
    plan = {
      name          = var.plan_role_name
      subjects      = ["repo:${local.repo}:pull_request"]
      executor_role = var.plan_executor_role_name
      state_write   = false
    }
    apply = {
      name          = var.apply_role_name
      subjects      = ["repo:${local.repo}:environment:${var.apply_environment}"]
      executor_role = var.apply_executor_role_name
      state_write   = true
    }
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://${local.oidc_host}"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.thumbprint_list

  tags = var.tags
}

data "aws_iam_policy_document" "trust" {
  for_each = local.roles

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Exact subject match: no wildcards, so forks and other repos can't assume.
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = each.value.subjects
    }
  }
}

resource "aws_iam_role" "ci" {
  for_each = local.roles

  name                 = each.value.name
  description          = "GitHub Actions ${each.key} role for ${local.repo}"
  assume_role_policy   = data.aws_iam_policy_document.trust[each.key].json
  max_session_duration = 3600

  tags = var.tags
}

data "aws_iam_policy_document" "ci" {
  for_each = local.roles

  # Hop into the matching executor role in member accounts of this org only.
  statement {
    sid       = "AssumeExecutorRoleInOrg"
    effect    = "Allow"
    actions   = ["sts:AssumeRole", "sts:TagSession"]
    resources = ["arn:${data.aws_partition.current.partition}:iam::*:role/${each.value.executor_role}"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceOrgID"
      values   = [var.organization_id]
    }
  }

  statement {
    sid       = "StateBucketList"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [var.state_bucket_arn]
  }

  statement {
    sid    = "StateObjects"
    effect = "Allow"
    actions = concat(
      ["s3:GetObject"],
      each.value.state_write ? ["s3:PutObject", "s3:DeleteObject"] : []
    )
    resources = ["${var.state_bucket_arn}/*"]
  }

  # Plans still take the lock so a plan never races an apply.
  statement {
    sid       = "StateLock"
    effect    = "Allow"
    actions   = ["dynamodb:DescribeTable", "dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:DeleteItem"]
    resources = [var.lock_table_arn]
  }

  dynamic "statement" {
    for_each = var.state_kms_key_arn == null ? [] : [1]
    content {
      sid    = "StateKms"
      effect = "Allow"
      actions = concat(
        ["kms:Decrypt", "kms:DescribeKey"],
        each.value.state_write ? ["kms:Encrypt", "kms:GenerateDataKey"] : []
      )
      resources = [var.state_kms_key_arn]
    }
  }
}

resource "aws_iam_role_policy" "ci" {
  for_each = local.roles

  name   = "landing-zone-ci"
  role   = aws_iam_role.ci[each.key].id
  policy = data.aws_iam_policy_document.ci[each.key].json
}
