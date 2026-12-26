# ---------------------------------------------------------------------------
# Feature Toggles
# ---------------------------------------------------------------------------

variable "enable_authd_sidecar" {
  type        = bool
  default     = true
  description = "Deploy the hardened 23pass-authd Kubernetes Deployment, Service, optional PDB, and optional NetworkPolicy."
}

variable "enable_proxy_ingress" {
  type        = bool
  default     = false
  description = "Deploy callback Ingress routing (/__23pass/callback) and emit NGINX, Traefik, and Istio/Envoy integration snippets."
}

# ---------------------------------------------------------------------------
# Shared Metadata
# ---------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "pass23-authd"
  description = "Base name for Kubernetes resources."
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

# ---------------------------------------------------------------------------
# Authd Sidecar Inputs (used when enable_authd_sidecar = true)
# ---------------------------------------------------------------------------

variable "pass23_site_key" {
  type        = string
  default     = null
  description = "23Pass Site public key (pk_live_... or pk_test_...) (required when enable_authd_sidecar = true)."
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
  description = "Existing Kubernetes Secret name (e.g. from External Secrets Operator, Sealed Secrets, or CSI Secrets Store) containing PASS23_SECRET_KEY."
}

variable "secret_key_name" {
  type        = string
  default     = "PASS23_SECRET_KEY"
  description = "Key inside the Kubernetes Secret holding the 23Pass Site secret key."
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "23Pass authentication and policy control-plane origin URL."
}

variable "pass23_trusted_geo_provider" {
  type        = string
  default     = "edge"
  description = "Trusted geolocation provider for 23pass-authd: auto, edge, cloudflare, vercel, cloudfront, gcp, or none."
}

variable "pass23_proxy_type" {
  type        = string
  default     = "nginx"
  description = "Reverse proxy header dialect expected by 23pass-authd: auto, nginx, traefik, caddy, or envoy."
}

variable "pass23_proxy_mode" {
  type        = string
  default     = "standard"
  description = "Default auth response mode for /check: standard (Traefik/Caddy/Envoy) or nginx."
}

variable "pass23_trusted_proxy_hops" {
  type        = number
  default     = 1
  description = "Number of trusted reverse proxies appending to X-Forwarded-For (1 to 10)."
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
}

variable "image_pull_secrets" {
  type        = list(string)
  default     = []
  description = "Optional list of imagePullSecrets names for private container registries."
}

variable "port" {
  type        = number
  default     = 2323
  description = "Container and ClusterIP Service port for 23pass-authd."
}

variable "replicas" {
  type        = number
  default     = 2
  description = "Number of 23pass-authd Deployment replicas."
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
  description = "Create a PodDisruptionBudget. When null, automatically defaults to true if replicas >= 2 and false otherwise."
}

variable "pdb_min_available" {
  type        = string
  default     = "1"
  description = "Minimum available pods enforced by the PodDisruptionBudget."
}

variable "enable_network_policy" {
  type        = bool
  default     = false
  description = "Create a Kubernetes NetworkPolicy restricting TCP ingress on the authd port to allowed_ingress_sources and restricting egress to DNS and HTTPS."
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
  description = "Allowed HTTPS (TCP 443) destination CIDRs for 23pass-authd policy sync when enable_network_policy = true (cloud metadata 169.254.169.254/32 is always excluded)."
}

# ---------------------------------------------------------------------------
# Proxy Ingress Wiring Inputs (used when enable_proxy_ingress = true)
# ---------------------------------------------------------------------------

variable "ingress_name" {
  type        = string
  default     = null
  description = "Optional name for the /__23pass/callback Ingress (defaults to \"<name>-callback\")."
}

variable "ingress_service_name" {
  type        = string
  default     = null
  description = "Existing 23pass-authd Service name when enable_authd_sidecar = false."
}

variable "ingress_hosts" {
  type        = list(string)
  default     = []
  description = "Protected hostnames routed on /__23pass/callback to 23pass-authd."
}

variable "create_callback_ingress" {
  type        = bool
  default     = true
  description = "Create a kubernetes_ingress_v1 resource routing /__23pass/callback to 23pass-authd for each host in ingress_hosts."
}

variable "ingress_class_name" {
  type        = string
  default     = "nginx"
  description = "Kubernetes IngressClass name for the callback Ingress."
}

variable "ingress_tls_secret_name" {
  type        = string
  default     = null
  description = "Optional TLS Secret name attached to the callback Ingress for ingress_hosts."
}

variable "ingress_annotations" {
  type        = map(string)
  default     = {}
  description = "Optional extra annotations merged onto the callback Ingress."
}

variable "istio_provider_name" {
  type        = string
  default     = "pass23-authd"
  description = "Istio meshConfig extensionProvider name emitted in istio_envoy_ext_authz_yaml."
}

variable "istio_target_namespace" {
  type        = string
  default     = "istio-system"
  description = "Namespace for the emitted Istio AuthorizationPolicy manifest."
}

variable "istio_workload_selector" {
  type        = map(string)
  default     = { "istio" = "ingressgateway" }
  description = "Workload selector matchLabels for the emitted Istio AuthorizationPolicy manifest."
}
