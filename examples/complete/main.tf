terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }
}

provider "google" {
  project = "example-project"
}

module "cloud_armor" {
  source = "../../"

  project_id          = "example-project"
  name                = "edge-waf-policy"
  type                = "CLOUD_ARMOR_EDGE"
  default_rule_action = "allow"

  enable_adaptive_protection          = true
  adaptive_protection_rule_visibility = "PREMIUM"

  enable_advanced_options = true
  json_parsing            = "STANDARD"
  log_level               = "VERBOSE"

  rules = {
    "block-known-bad-ranges" = {
      action        = "deny(403)"
      priority      = 100
      description   = "Block known-bad source ranges"
      src_ip_ranges = ["198.51.100.0/24"]
    }

    "block-sqli" = {
      action      = "deny(403)"
      priority    = 200
      description = "Preconfigured WAF: SQL injection"
      expression  = "evaluatePreconfiguredExpr('sqli-stable')"
    }

    "block-xss" = {
      action      = "deny(403)"
      priority    = 201
      description = "Preconfigured WAF: cross-site scripting"
      expression  = "evaluatePreconfiguredExpr('xss-stable')"
    }

    "rate-limit-api" = {
      action      = "rate_based_ban"
      priority    = 300
      description = "Rate-limit and temporarily ban abusive API callers"
      expression  = "request.path.startsWith('/api/')"

      rate_limit_options = {
        conform_action   = "allow"
        exceed_action    = "deny(429)"
        enforce_on_key   = "IP"
        ban_duration_sec = 300

        rate_limit_threshold = {
          count        = 100
          interval_sec = 60
        }

        ban_threshold = {
          count        = 1000
          interval_sec = 600
        }
      }
    }
  }
}
