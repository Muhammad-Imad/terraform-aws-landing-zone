###############################################################################
# AWS Network Firewall
#
# Policy design (strict rule order, default drop):
#   1. Stateless engine forwards everything to the stateful engine.
#   2. allow-east-west : pass traffic between internal ranges (spoke <-> spoke,
#                        inter-region). Tighten per environment as needed.
#   3. egress-allowlist: outbound HTTP/HTTPS is only allowed to the listed
#                        domains (matched on HTTP Host / TLS SNI).
#   4. Default action  : drop established flows that matched nothing, and
#                        alert on them. TCP handshakes are let through so the
#                        SNI/Host can be inspected before a verdict is made.
###############################################################################

resource "aws_networkfirewall_rule_group" "allow_east_west" {
  name     = "${var.name}-${var.region_short}-allow-east-west"
  type     = "STATEFUL"
  capacity = 100

  rule_group {
    rule_variables {
      ip_sets {
        key = "INTERNAL_NET"
        ip_set {
          definition = var.internal_cidrs
        }
      }
    }

    rules_source {
      rules_string = <<-EOT
        pass ip $INTERNAL_NET any -> $INTERNAL_NET any (msg:"allow internal east-west"; sid:1000001; rev:1;)
      EOT
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = var.tags
}

resource "aws_networkfirewall_rule_group" "egress_allowlist" {
  name     = "${var.name}-${var.region_short}-egress-allowlist"
  type     = "STATEFUL"
  capacity = 100

  rule_group {
    rule_variables {
      ip_sets {
        key = "HOME_NET"
        ip_set {
          definition = var.internal_cidrs
        }
      }
    }

    rules_source {
      rules_source_list {
        generated_rules_type = "ALLOWLIST"
        target_types         = ["HTTP_HOST", "TLS_SNI"]
        targets              = var.egress_allowed_domains
      }
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = var.tags
}

resource "aws_networkfirewall_firewall_policy" "this" {
  name = "${var.name}-${var.region_short}-policy"

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]

    stateful_engine_options {
      rule_order = "STRICT_ORDER"
    }

    stateful_default_actions = ["aws:drop_established", "aws:alert_established"]

    stateful_rule_group_reference {
      priority     = 100
      resource_arn = aws_networkfirewall_rule_group.allow_east_west.arn
    }

    stateful_rule_group_reference {
      priority     = 200
      resource_arn = aws_networkfirewall_rule_group.egress_allowlist.arn
    }
  }

  tags = var.tags
}

resource "aws_networkfirewall_firewall" "this" {
  name                = "${var.name}-${var.region_short}-firewall"
  firewall_policy_arn = aws_networkfirewall_firewall_policy.this.arn
  vpc_id              = aws_vpc.inspection.id

  # Protect against accidental deletion / subnet changes of a critical choke point.
  delete_protection                 = var.firewall_delete_protection
  subnet_change_protection          = var.firewall_delete_protection
  firewall_policy_change_protection = false

  dynamic "subnet_mapping" {
    for_each = aws_subnet.firewall[*].id
    content {
      subnet_id = subnet_mapping.value
    }
  }

  tags = merge(var.tags, { Name = "${var.name}-${var.region_short}-firewall" })
}

# -----------------------------------------------------------------------------
# Firewall logging: alerts and flow logs to CloudWatch Logs
# -----------------------------------------------------------------------------
# tfsec:ignore:aws-cloudwatch-log-group-customer-key firewall logs use the default service encryption
resource "aws_cloudwatch_log_group" "firewall" {
  for_each = toset(["alert", "flow"])

  name              = "/aws/network-firewall/${var.name}-${var.region_short}/${each.key}"
  retention_in_days = var.log_retention_days
}

resource "aws_networkfirewall_logging_configuration" "this" {
  firewall_arn = aws_networkfirewall_firewall.this.arn

  logging_configuration {
    log_destination_config {
      log_type             = "ALERT"
      log_destination_type = "CloudWatchLogs"
      log_destination = {
        logGroup = aws_cloudwatch_log_group.firewall["alert"].name
      }
    }

    log_destination_config {
      log_type             = "FLOW"
      log_destination_type = "CloudWatchLogs"
      log_destination = {
        logGroup = aws_cloudwatch_log_group.firewall["flow"].name
      }
    }
  }
}
