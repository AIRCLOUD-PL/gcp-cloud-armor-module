# Google Cloud Armor security policy (WAF / DDoS layer), meant to sit in
# front of a backend service created by gcp-load-balancer-module - attach
# this module's security_policy_self_link output to that module's
# `backends[*].security_policy` input.
#
# The default rule at priority 2147483647 is always present - GCP's own API
# requires a security policy to have one, and omitting it here is a common
# source of a perpetual plan/apply diff - so it's managed by this module
# rather than left to the caller.

resource "google_compute_security_policy" "this" {
  name        = var.name
  project     = var.project_id
  description = var.description
  type        = var.type

  dynamic "adaptive_protection_config" {
    for_each = var.enable_adaptive_protection ? [1] : []
    content {
      layer_7_ddos_defense_config {
        enable          = true
        rule_visibility = var.adaptive_protection_rule_visibility
      }
    }
  }

  dynamic "advanced_options_config" {
    for_each = var.enable_advanced_options ? [1] : []
    content {
      json_parsing = var.json_parsing
      log_level    = var.log_level
    }
  }

  # Mandatory default rule - lowest priority, catches anything not matched
  # by a rule in var.rules.
  rule {
    action      = var.default_rule_action
    priority    = 2147483647
    description = "Default rule, lower priority than any rule in var.rules"

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }

  dynamic "rule" {
    for_each = var.rules
    content {
      action      = rule.value.action
      priority    = rule.value.priority
      description = rule.value.description
      preview     = rule.value.preview

      dynamic "match" {
        for_each = rule.value.expression != null ? [rule.value.expression] : []
        content {
          expr {
            expression = match.value
          }
        }
      }

      dynamic "match" {
        for_each = rule.value.expression == null ? [rule.value.src_ip_ranges] : []
        content {
          versioned_expr = "SRC_IPS_V1"
          config {
            src_ip_ranges = match.value
          }
        }
      }

      dynamic "rate_limit_options" {
        for_each = rule.value.rate_limit_options != null ? [rule.value.rate_limit_options] : []
        content {
          conform_action      = rate_limit_options.value.conform_action
          exceed_action       = rate_limit_options.value.exceed_action
          enforce_on_key      = rate_limit_options.value.enforce_on_key
          enforce_on_key_name = rate_limit_options.value.enforce_on_key_name
          ban_duration_sec    = rate_limit_options.value.ban_duration_sec

          rate_limit_threshold {
            count        = rate_limit_options.value.rate_limit_threshold.count
            interval_sec = rate_limit_options.value.rate_limit_threshold.interval_sec
          }

          dynamic "ban_threshold" {
            for_each = rate_limit_options.value.ban_threshold != null ? [rate_limit_options.value.ban_threshold] : []
            content {
              count        = ban_threshold.value.count
              interval_sec = ban_threshold.value.interval_sec
            }
          }
        }
      }
    }
  }
}
