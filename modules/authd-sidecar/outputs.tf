output "namespace" {
  description = "Kubernetes namespace hosting 23pass-authd."
  value       = local.effective_namespace
}

output "service_name" {
  description = "ClusterIP Kubernetes Service name for 23pass-authd."
  value       = kubernetes_service_v1.this.metadata[0].name
}

output "service_dns_name" {
  description = "Cluster-internal FQDN of the 23pass-authd Service."
  value       = local.service_dns_name
}

output "auth_check_url" {
  description = "External auth subrequest URL for Traefik forwardAuth, Caddy forward_auth, and Envoy/Istio ext_authz."
  value       = "http://${local.service_dns_name}:${var.port}/check"
}

output "nginx_auth_check_url" {
  description = "Dedicated NGINX auth_request subrequest URL (returns 401 + X-23Pass-Redirect and mirrored Set-Cookie headers)."
  value       = "http://${local.service_dns_name}:${var.port}/_23pass_auth_nginx"
}

output "callback_service_port" {
  description = "Service port to target when routing /__23pass/callback to 23pass-authd."
  value       = var.port
}

output "secret_name" {
  description = "Kubernetes Secret name supplying PASS23_SECRET_KEY to 23pass-authd."
  value       = local.effective_secret_name
}
