###############################################################################
# Terraform executor roles in every member account (CloudFormation StackSet)
#
# Run from the management account. A SERVICE_MANAGED StackSet with
# auto-deployment creates two roles in every account of the target OUs,
# including accounts created later:
#
#   lz-tf-plan  - ReadOnlyAccess. Trusts only the lz-ci-plan role in the CI/CD
#                 account.
#   lz-tf-apply - AdministratorAccess. Trusts only the lz-ci-apply role in the
#                 CI/CD account.
#
# Note: StackSets never deploy into the management account itself, so the
# management-account roots (organization-hub, identity-hub) are deliberately
# NOT reachable from CI. They are applied manually by a break-glass operator.
###############################################################################

data "aws_partition" "current" {}

locals {
  ci_role_arn = {
    plan  = "arn:${data.aws_partition.current.partition}:iam::${var.cicd_account_id}:role/${var.ci_plan_role_name}"
    apply = "arn:${data.aws_partition.current.partition}:iam::${var.cicd_account_id}:role/${var.ci_apply_role_name}"
  }

  template = {
    AWSTemplateFormatVersion = "2010-09-09"
    Description              = "Landing zone Terraform executor roles (managed by Terraform via StackSet)"
    Resources = {
      PlanRole = {
        Type = "AWS::IAM::Role"
        Properties = {
          RoleName           = var.plan_role_name
          MaxSessionDuration = 3600
          ManagedPolicyArns  = ["arn:${data.aws_partition.current.partition}:iam::aws:policy/ReadOnlyAccess"]
          AssumeRolePolicyDocument = {
            Version = "2012-10-17"
            Statement = [{
              Effect    = "Allow"
              Principal = { AWS = local.ci_role_arn.plan }
              Action    = ["sts:AssumeRole", "sts:TagSession"]
            }]
          }
        }
      }
      ApplyRole = {
        Type = "AWS::IAM::Role"
        Properties = {
          RoleName           = var.apply_role_name
          MaxSessionDuration = 3600
          ManagedPolicyArns  = ["arn:${data.aws_partition.current.partition}:iam::aws:policy/AdministratorAccess"]
          AssumeRolePolicyDocument = {
            Version = "2012-10-17"
            Statement = [{
              Effect    = "Allow"
              Principal = { AWS = local.ci_role_arn.apply }
              Action    = ["sts:AssumeRole", "sts:TagSession"]
            }]
          }
        }
      }
    }
  }
}

resource "aws_cloudformation_stack_set" "this" {
  name             = var.stack_set_name
  description      = "Terraform plan/apply executor roles for the landing zone CI"
  permission_model = "SERVICE_MANAGED"
  capabilities     = ["CAPABILITY_NAMED_IAM"]
  template_body    = jsonencode(local.template)

  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = false
  }

  operation_preferences {
    failure_tolerance_percentage = 10
    max_concurrent_percentage    = 50
  }

  # IAM is global, so the roles only need deploying in one region.
  lifecycle {
    ignore_changes = [administration_role_arn]
  }

  tags = var.tags
}

resource "aws_cloudformation_stack_set_instance" "this" {
  stack_set_name = aws_cloudformation_stack_set.this.name
  region         = var.deployment_region

  deployment_targets {
    organizational_unit_ids = var.target_ou_ids
  }
}
