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
  name                = "default-deny-policy"
  default_rule_action = "deny(403)"

  rules = {
    "allow-office-vpn" = {
      action        = "allow"
      priority      = 1000
      description   = "Allow the corporate VPN egress range"
      src_ip_ranges = ["203.0.113.0/24"]
    }
  }
}
