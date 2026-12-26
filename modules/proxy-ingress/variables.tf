variable "name" {
  type        = string
  default     = "pass23-authd-callback"
  description = "Name for the /__23pass/callback Ingress and emitted Traefik/Istio manifests."
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace where the 23pass-authd Service is deployed."
}

variable "service_name" {
  type        = string
  description = "Name of the 23pass-authd ClusterIP Kubernetes Service."
}

variable "service_port" {
  type        = number
  default     = 2323
  description = "Port exposed by the 23pass-authd Kubernetes Service."

  validation {
    condition     = var.service_port >= 1 && var.service_port <= 65535
    error_message = "service_port must be between 1 and 65535."
  }
}

variable "hosts" {
  type        = list(string)
  default     = []
  description = "Protected hostnames routed on /__23pass/callback directly to 23pass-authd."
}

variable "create_callback_ingress" {
  type        = bool
  default     = true
  description = "Create a kubernetes_ingress_v1 resource routing /__23pass/callback to 23pass-authd for each host in hosts."
}

variable "ingress_class_name" {
  type        = string
  default     = "nginx"
  description = "Kubernetes IngressClass name for the callback Ingress."
}

variable "tls_secret_name" {
  type        = string
  default     = null
  description = "Optional TLS Secret name attached to the callback Ingress for hosts."
}

variable "ingress_annotations" {
  type        = map(string)
  default     = {}
  description = "Optional extra annotations merged onto the callback Ingress."
}

variable "labels" {
  type        = map(string)
  default     = {}
  description = "Additional Kubernetes labels merged onto the callback Ingress."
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
