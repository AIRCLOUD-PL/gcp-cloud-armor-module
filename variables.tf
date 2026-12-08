variable "project_id" {
  description = "ID of the GCP project where the security policy will be created"
  type        = string
}

variable "name" {
  description = "Name of the Cloud Armor security policy"
  type        = string
}

variable "description" {
  description = "Description of the security policy"
  type        = string
  default     = null
}

variable "type" {
  description = "Policy type: CLOUD_ARMOR (backend-service-attached), CLOUD_ARMOR_EDGE (backend-bucket/CDN-attached), CLOUD_ARMOR_INTERNAL_SERVICE or CLOUD_ARMOR_NETWORK"
  type        = string
  default     = "CLOUD_ARMOR"

  validation {
    condition     = contains(["CLOUD_ARMOR", "CLOUD_ARMOR_EDGE", "CLOUD_ARMOR_INTERNAL_SERVICE", "CLOUD_ARMOR_NETWORK"], var.type)
    error_message = "type must be one of CLOUD_ARMOR, CLOUD_ARMOR_EDGE, CLOUD_ARMOR_INTERNAL_SERVICE, CLOUD_ARMOR_NETWORK."
  }
}

variable "default_rule_action" {
  description = "Action for the mandatory default rule (priority 2147483647) evaluated when no other rule matches"
  type        = string
  default     = "allow"

  validation {
    condition     = contains(["allow", "deny(403)", "deny(404)", "deny(502)"], var.default_rule_action)
    error_message = "default_rule_action must be one of allow, deny(403), deny(404), deny(502)."
  }
}

variable "enable_adaptive_protection" {
  description = "Enable Cloud Armor Adaptive Protection (Layer 7 DDoS defense)"
  type        = bool
  default     = false
}

variable "adaptive_protection_rule_visibility" {
  description = "Rule visibility for Adaptive Protection alerts: STANDARD or PREMIUM"
  type        = string
  default     = "STANDARD"

  validation {
    condition     = contains(["STANDARD", "PREMIUM"], var.adaptive_protection_rule_visibility)
    error_message = "adaptive_protection_rule_visibility must be STANDARD or PREMIUM."
  }
}

variable "enable_advanced_options" {
  description = "Set advanced_options_config (JSON parsing and logging verbosity) explicitly instead of leaving GCP defaults"
  type        = bool
  default     = false
}

variable "json_parsing" {
  description = "JSON parsing mode for request bodies, used when enable_advanced_options = true"
  type        = string
  default     = "DISABLED"

  validation {
    condition     = contains(["DISABLED", "STANDARD"], var.json_parsing)
    error_message = "json_parsing must be DISABLED or STANDARD."
  }
}

variable "log_level" {
  description = "Logging verbosity, used when enable_advanced_options = true"
  type        = string
  default     = "NORMAL"

  validation {
    condition     = contains(["NORMAL", "VERBOSE"], var.log_level)
    error_message = "log_level must be NORMAL or VERBOSE."
  }
}

variable "rules" {
  description = <<-EOT
    Map of Cloud Armor rules, keyed by logical rule name. Exactly one of
    `src_ip_ranges` or `expression` must be set per rule:
    - `src_ip_ranges` produces a simple SRC_IPS_V1 match (IP allow/deny lists).
    - `expression` produces a custom CEL match expression - including
      GCP's preconfigured WAF rules, invoked as e.g.
      "evaluatePreconfiguredExpr('xss-stable')".

    Priority 2147483647 is reserved for the module-managed default rule
    (see var.default_rule_action) and must not be reused here.
  EOT
  type = map(object({
    action      = string
    priority    = number
    description = optional(string, null)
    preview     = optional(bool, false)

    src_ip_ranges = optional(list(string), null)
    expression    = optional(string, null)

    rate_limit_options = optional(object({
      conform_action      = string
      exceed_action       = string
      enforce_on_key      = optional(string, "IP")
      enforce_on_key_name = optional(string, null)
      ban_duration_sec    = optional(number, null)
      rate_limit_threshold = object({
        count        = number
        interval_sec = number
      })
      ban_threshold = optional(object({
        count        = number
        interval_sec = number
      }), null)
    }), null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.rules : v.priority != 2147483647
    ])
    error_message = "Priority 2147483647 is reserved for the module-managed default rule - choose another priority."
  }

  validation {
    condition = alltrue([
      for k, v in var.rules : (v.src_ip_ranges != null) != (v.expression != null)
    ])
    error_message = "Each rule must set exactly one of src_ip_ranges or expression, not both and not neither."
  }

  validation {
    condition = alltrue([
      for k, v in var.rules : contains(["allow", "deny(403)", "deny(404)", "deny(502)", "throttle", "rate_based_ban", "redirect"], v.action)
    ])
    error_message = "Each rule's action must be one of allow, deny(403), deny(404), deny(502), throttle, rate_based_ban, redirect."
  }
}
