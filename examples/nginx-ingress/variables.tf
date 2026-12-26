variable "namespace" {
  type        = string
  default     = "pass23-system"
  description = "Kubernetes namespace for 23pass-authd."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site public key (pk_live_...)."
}

variable "pass23_secret_key" {
  type        = string
  sensitive   = true
  description = "23Pass Site secret key (prefer existing_secret_name in production)."
}

variable "hosts" {
  type        = list(string)
  description = "Protected hostnames served behind NGINX Ingress Controller."
}

variable "tls_secret_name" {
  type        = string
  default     = null
  description = "Optional TLS Secret name for the callback Ingress."
}
