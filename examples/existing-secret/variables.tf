variable "namespace" {
  type        = string
  default     = "pass23-system"
  description = "Existing Kubernetes namespace where the secret is synced."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site public key (pk_live_...)."
}

variable "existing_secret_name" {
  type        = string
  description = "Existing Kubernetes Secret name synced by External Secrets Operator, Sealed Secrets, or CSI."
}

variable "secret_key_name" {
  type        = string
  default     = "PASS23_SECRET_KEY"
  description = "Key inside the existing Kubernetes Secret storing the 23Pass secret key."
}
