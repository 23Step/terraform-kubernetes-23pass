variable "namespace" {
  type        = string
  default     = "pass23-system"
  description = "Kubernetes namespace for 23pass-authd."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site public key (pk_live_...)."
}

variable "existing_secret_name" {
  type        = string
  description = "Existing Kubernetes Secret name (e.g. synced by External Secrets Operator) containing PASS23_SECRET_KEY."
}

variable "ingress_hosts" {
  type        = list(string)
  description = "Protected hostnames routed on /__23pass/callback to 23pass-authd."
}

variable "tls_secret_name" {
  type        = string
  default     = null
  description = "Optional TLS Secret name attached to the callback Ingress."
}
