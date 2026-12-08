<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# gcp-cloud-armor-module

**Google Cloud Armor Terraform module — WAF and DDoS security policy, parameterised, google 8.x, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/gcp-cloud-armor-module?sort=semver)](https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module/releases)

This Terraform module creates a Google Cloud Armor security policy (`google_compute_security_policy`) — the WAF/DDoS layer that sits in front of a backend service, typically one created by [`gcp-load-balancer-module`](https://github.com/AIRCLOUD-PL/gcp-load-balancer-module).

## Features

- **Rules as a Map**: `rules` is `map(object(...))` keyed by a logical name, not a list — add or remove one rule without renumbering the rest
- **IP-Match or CEL Expression Rules**: Each rule is either a simple `src_ip_ranges` allow/deny list, or a custom CEL `expression` — including GCP's preconfigured WAF signatures (`evaluatePreconfiguredExpr('sqli-stable')`, `'xss-stable'`, etc.)
- **Mandatory Default Rule, Managed For You**: The priority-`2147483647` catch-all rule GCP's API requires is always created from `var.default_rule_action` — a rule the catalog has previously seen cause a perpetual plan/apply diff when left to the caller
- **Rate Limiting & Banning**: `rate_limit_options` on any rule, including threshold-based temporary bans
- **Adaptive Protection**: Optional Layer 7 DDoS defense (`enable_adaptive_protection`), with `STANDARD` or `PREMIUM` rule visibility
- **Policy Types**: `CLOUD_ARMOR` (backend-service-attached), `CLOUD_ARMOR_EDGE` (CDN/backend-bucket-attached), `CLOUD_ARMOR_INTERNAL_SERVICE`, `CLOUD_ARMOR_NETWORK`

## Usage

Pin the module to a release tag:

```hcl
module "cloud_armor" {
  source = "git::https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module.git?ref=v1.0.0"

  project_id          = "my-gcp-project"
  name                = "default-deny-policy"
  default_rule_action = "deny(403)"

  rules = {
    "allow-office-vpn" = {
      action        = "allow"
      priority      = 1000
      src_ip_ranges = ["203.0.113.0/24"]
    }
  }
}
```

Attach it to a load balancer backend built with `gcp-load-balancer-module`:

```hcl
module "backend_security" {
  source = "git::https://github.com/AIRCLOUD-PL/gcp-cloud-armor-module.git?ref=v1.0.0"
  # ...
}

module "load_balancer" {
  source = "git::https://github.com/AIRCLOUD-PL/gcp-load-balancer-module.git?ref=v1.0.0"

  backends = {
    "web" = {
      security_policy = module.backend_security.security_policy_self_link
      # ...
    }
  }
}
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs), [Outputs](#outputs)). Worked examples live in [`examples/`](examples/):

- [Basic](./examples/basic/) — default-deny policy with a single IP allowlist rule
- [Complete](./examples/complete/) — edge WAF policy with Adaptive Protection, preconfigured SQLi/XSS rules, an IP denylist and a rate-limit-and-ban rule

## Security Features

- **Fail-Closed by Default is a Caller Choice, Not a Trap**: `default_rule_action` has no insecure default baked in silently — set it to `deny(403)` for an allowlist-style policy, or `allow` for a denylist-style one; both are first-class, explicit inputs
- **Preconfigured WAF Signatures**: Google-maintained SQLi/XSS/LFI/RFI rule sets are one `expression` string away, so a caller doesn't need to hand-write CEL for common attack classes
- **Rate Limiting Independent of Blocking**: `rate_limit_options` lets a rule throttle or temporarily ban a source without an outright, permanent block
- **Adaptive Protection Visibility**: `PREMIUM` rule visibility surfaces Google's own ML-generated signatures for review before they're relied on

This module does not configure `recaptcha_options_config` or per-rule `preconfigured_waf_config` exclusions — add those as a follow-up if a specific rule needs a reCAPTCHA challenge or a WAF exclusion.

## Contributing

See the [catalog-wide contribution guide](https://github.com/AIRCLOUD-PL/.github/blob/main/.github/CONTRIBUTING.md) — this repo inherits it automatically and doesn't need its own copy.

## License

MIT — see [LICENSE](LICENSE).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 8.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | 8.12.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google_compute_security_policy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_security_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_adaptive_protection_rule_visibility"></a> [adaptive\_protection\_rule\_visibility](#input\_adaptive\_protection\_rule\_visibility) | Rule visibility for Adaptive Protection alerts: STANDARD or PREMIUM | `string` | `"STANDARD"` | no |
| <a name="input_default_rule_action"></a> [default\_rule\_action](#input\_default\_rule\_action) | Action for the mandatory default rule (priority 2147483647) evaluated when no other rule matches | `string` | `"allow"` | no |
| <a name="input_description"></a> [description](#input\_description) | Description of the security policy | `string` | `null` | no |
| <a name="input_enable_adaptive_protection"></a> [enable\_adaptive\_protection](#input\_enable\_adaptive\_protection) | Enable Cloud Armor Adaptive Protection (Layer 7 DDoS defense) | `bool` | `false` | no |
| <a name="input_enable_advanced_options"></a> [enable\_advanced\_options](#input\_enable\_advanced\_options) | Set advanced\_options\_config (JSON parsing and logging verbosity) explicitly instead of leaving GCP defaults | `bool` | `false` | no |
| <a name="input_json_parsing"></a> [json\_parsing](#input\_json\_parsing) | JSON parsing mode for request bodies, used when enable\_advanced\_options = true | `string` | `"DISABLED"` | no |
| <a name="input_log_level"></a> [log\_level](#input\_log\_level) | Logging verbosity, used when enable\_advanced\_options = true | `string` | `"NORMAL"` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of the Cloud Armor security policy | `string` | n/a | yes |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | ID of the GCP project where the security policy will be created | `string` | n/a | yes |
| <a name="input_rules"></a> [rules](#input\_rules) | Map of Cloud Armor rules, keyed by logical rule name. Exactly one of<br/>`src_ip_ranges` or `expression` must be set per rule:<br/>- `src_ip_ranges` produces a simple SRC\_IPS\_V1 match (IP allow/deny lists).<br/>- `expression` produces a custom CEL match expression - including<br/>  GCP's preconfigured WAF rules, invoked as e.g.<br/>  "evaluatePreconfiguredExpr('xss-stable')".<br/><br/>Priority 2147483647 is reserved for the module-managed default rule<br/>(see var.default\_rule\_action) and must not be reused here. | <pre>map(object({<br/>    action      = string<br/>    priority    = number<br/>    description = optional(string, null)<br/>    preview     = optional(bool, false)<br/><br/>    src_ip_ranges = optional(list(string), null)<br/>    expression    = optional(string, null)<br/><br/>    rate_limit_options = optional(object({<br/>      conform_action      = string<br/>      exceed_action       = string<br/>      enforce_on_key      = optional(string, "IP")<br/>      enforce_on_key_name = optional(string, null)<br/>      ban_duration_sec    = optional(number, null)<br/>      rate_limit_threshold = object({<br/>        count        = number<br/>        interval_sec = number<br/>      })<br/>      ban_threshold = optional(object({<br/>        count        = number<br/>        interval_sec = number<br/>      }), null)<br/>    }), null)<br/>  }))</pre> | `{}` | no |
| <a name="input_type"></a> [type](#input\_type) | Policy type: CLOUD\_ARMOR (backend-service-attached), CLOUD\_ARMOR\_EDGE (backend-bucket/CDN-attached), CLOUD\_ARMOR\_INTERNAL\_SERVICE or CLOUD\_ARMOR\_NETWORK | `string` | `"CLOUD_ARMOR"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_security_policy_fingerprint"></a> [security\_policy\_fingerprint](#output\_security\_policy\_fingerprint) | The fingerprint of the security policy, used internally by GCP to detect concurrent modifications |
| <a name="output_security_policy_id"></a> [security\_policy\_id](#output\_security\_policy\_id) | The ID of the Cloud Armor security policy |
| <a name="output_security_policy_self_link"></a> [security\_policy\_self\_link](#output\_security\_policy\_self\_link) | The self-link of the Cloud Armor security policy - pass this into gcp-load-balancer-module's backends[*].security\_policy input |
<!-- END_TF_DOCS -->

---

## Part of the AIRCLOUD Terraform module catalog

Browse all modules with usage snippets in the [module catalog](https://aircloud-pl.github.io/) or on [github.com/AIRCLOUD-PL](https://github.com/AIRCLOUD-PL). Built and maintained by [AIRCLOUD](https://aircloud.com.pl): DevOps, cloud and AI engineering. Need a hand with GCP landing zones or platform engineering? See [aircloud.com.pl/consulting](https://aircloud.com.pl/consulting).
