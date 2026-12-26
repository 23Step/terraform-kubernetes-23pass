variable "name" {
  type        = string
  default     = "pass23-authd"
  description = "Base name for the Kubernetes Deployment, Service, Secret, PDB, and NetworkPolicy."

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.name)) && length(var.name) <= 63
    error_message = "name must be a valid DNS-1123 label (lowercase alphanumeric and hyphens, max 63 characters)."
  }
}

variable "namespace" {
  type        = string
  default     = "pass23-system"
  description = "Target Kubernetes namespace."
}

variable "create_namespace" {
  type        = bool
  default     = false
  description = "Create the target Kubernetes namespace before deploying resources."
}

variable "labels" {
  type        = map(string)
  default     = {}
  description = "Additional Kubernetes labels merged onto all created resources."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site public key (pk_live_... or pk_test_...)."

  validation {
    condition     = var.pass23_site_key != null && can(regex("^pk_(live|test)_[A-Za-z0-9_-]+$", var.pass23_site_key))
    error_message = "pass23_site_key must be a valid 23Pass Site key starting with pk_live_ or pk_test_."
  }
}

variable "pass23_secret_key" {
  type        = string
  default     = null
  sensitive   = true
  description = "23Pass Site secret key stored in a module-managed Kubernetes Secret. Mutually exclusive with existing_secret_name."
}

variable "existing_secret_name" {
  type        = string
  default     = null
  description = "Existing Kubernetes Secret name (e.g. from External Secrets Operator, Sealed Secrets, or CSI Secrets Store) containing PASS23_SECRET_KEY. Mutually exclusive with pass23_secret_key."
}

variable "secret_key_name" {
  type        = string
  default     = "PASS23_SECRET_KEY"
  description = "Key inside the Kubernetes Secret storing the 23Pass Site secret key."
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "23Pass authentication and policy control-plane origin URL."

  validation {
    condition     = can(regex("^https://", var.pass23_auth_origin))
    error_message = "pass23_auth_origin must start with https://."
  }
}

variable "pass23_trusted_geo_provider" {
  type        = string
  default     = "edge"
  description = "Trusted geolocation provider for 23pass-authd: auto, edge, cloudflare, vercel, cloudfront, gcp, or none."

  validation {
    condition     = contains(["auto", "edge", "cloudflare", "vercel", "cloudfront", "gcp", "none"], var.pass23_trusted_geo_provider)
    error_message = "pass23_trusted_geo_provider must be one of: auto, edge, cloudflare, vercel, cloudfront, gcp, none."
  }
}

variable "pass23_proxy_type" {
  type        = string
  default     = "nginx"
  description = "Reverse proxy header dialect expected by 23pass-authd: auto, nginx, traefik, caddy, or envoy."

  validation {
    condition     = contains(["auto", "nginx", "traefik", "caddy", "envoy"], var.pass23_proxy_type)
    error_message = "pass23_proxy_type must be one of: auto, nginx, traefik, caddy, envoy."
  }
}

variable "pass23_proxy_mode" {
  type        = string
  default     = "standard"
  description = "Default auth response mode for /check: standard (Traefik/Caddy/Envoy) or nginx."

  validation {
    condition     = contains(["standard", "nginx"], var.pass23_proxy_mode)
    error_message = "pass23_proxy_mode must be either \"standard\" or \"nginx\"."
  }
}

variable "pass23_trusted_proxy_hops" {
  type        = number
  default     = 1
  description = "Number of trusted reverse proxies appending to X-Forwarded-For (1 to 10)."

  validation {
    condition     = var.pass23_trusted_proxy_hops >= 1 && var.pass23_trusted_proxy_hops <= 10
    error_message = "pass23_trusted_proxy_hops must be between 1 and 10."
  }
}

variable "pass23_default_hostname" {
  type        = string
  default     = null
  description = "Optional fallback hostname (PASS23_DEFAULT_HOSTNAME) when requests omit Host/X-Forwarded-Host."
}

variable "image" {
  type        = string
  default     = "ghcr.io/23step/23pass-authd:latest"
  description = "Container image for 23pass-authd."
}

variable "image_pull_policy" {
  type        = string
  default     = "IfNotPresent"
  description = "Kubernetes container image pull policy (Always, IfNotPresent, or Never)."

  validation {
    condition     = contains(["Always", "IfNotPresent", "Never"], var.image_pull_policy)
    error_message = "image_pull_policy must be Always, IfNotPresent, or Never."
  }
}

variable "image_pull_secrets" {
  type        = list(string)
  default     = []
  description = "Optional list of imagePullSecrets names for private container registries."
}

variable "port" {
  type        = number
  default     = 2323
  description = "Container and ClusterIP Service listening port for 23pass-authd."

  validation {
    condition     = var.port >= 1 && var.port <= 65535
    error_message = "port must be between 1 and 65535."
  }
}

variable "replicas" {
  type        = number
  default     = 2
  description = "Number of 23pass-authd Deployment replicas."

  validation {
    condition     = var.replicas >= 1
    error_message = "replicas must be at least 1."
  }
}

variable "run_as_user" {
  type        = number
  default     = 1000
  description = "UID for Pod and container securityContext (1000 matches node:22-slim; set null on OpenShift restricted SCC)."
}

variable "run_as_group" {
  type        = number
  default     = 1000
  description = "GID for Pod and container securityContext (set null on OpenShift restricted SCC)."
}

variable "fs_group" {
  type        = number
  default     = 1000
  description = "fsGroup for Pod securityContext (set null on OpenShift restricted SCC)."
}

variable "cpu_request" {
  type        = string
  default     = "100m"
  description = "CPU request for each 23pass-authd container."
}

variable "memory_request" {
  type        = string
  default     = "128Mi"
  description = "Memory request for each 23pass-authd container."
}

variable "cpu_limit" {
  type        = string
  default     = "500m"
  description = "CPU limit for each 23pass-authd container."
}

variable "memory_limit" {
  type        = string
  default     = "256Mi"
  description = "Memory limit for each 23pass-authd container."
}

variable "enable_pdb" {
  type        = bool
  default     = null
  description = "Create a PodDisruptionBudget. When null, defaults to true when replicas >= 2 and false otherwise."
}

variable "pdb_min_available" {
  type        = string
  default     = "1"
  description = "Minimum available pods enforced by the PodDisruptionBudget."
}

variable "enable_network_policy" {
  type        = bool
  default     = false
  description = "Create a Kubernetes NetworkPolicy restricting TCP ingress on var.port to allowed_ingress_sources and restricting egress to DNS and HTTPS."
}

variable "allowed_ingress_sources" {
  type = list(object({
    namespace_labels = optional(map(string), {})
    pod_labels       = optional(map(string), {})
  }))
  default = [
    {
      namespace_labels = {
        "kubernetes.io/metadata.name" = "ingress-nginx"
      }
      pod_labels = {
        "app.kubernetes.io/name" = "ingress-nginx"
      }
    }
  ]
  description = "Allowed ingress controller / mesh proxy namespace and pod label selectors when enable_network_policy = true."
}

variable "egress_https_cidrs" {
  type        = list(string)
  default     = ["0.0.0.0/0"]
  description = "Allowed HTTPS (TCP 443) destination CIDRs for 23pass-authd policy sync when enable_network_policy = true (cloud metadata 169.254.169.254/32 is excluded from 0.0.0.0/0)."
}
