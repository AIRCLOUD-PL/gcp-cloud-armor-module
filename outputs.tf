output "security_policy_id" {
  description = "The ID of the Cloud Armor security policy"
  value       = google_compute_security_policy.this.id
}

output "security_policy_self_link" {
  description = "The self-link of the Cloud Armor security policy - pass this into gcp-load-balancer-module's backends[*].security_policy input"
  value       = google_compute_security_policy.this.self_link
}

output "security_policy_fingerprint" {
  description = "The fingerprint of the security policy, used internally by GCP to detect concurrent modifications"
  value       = google_compute_security_policy.this.fingerprint
}
