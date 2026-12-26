output "callback_ingress_name" {
  description = "Name of the created /__23pass/callback Kubernetes Ingress (null when create_callback_ingress = false or hosts is empty)."
  value       = length(kubernetes_ingress_v1.callback) > 0 ? kubernetes_ingress_v1.callback[0].metadata[0].name : null
}

output "nginx_ingress_annotations" {
  description = "Ready-to-merge NGINX Ingress Controller annotations pointing auth_request to 23pass-authd with spoof-stripping guidance."
  value       = local.nginx_ingress_annotations
}

output "traefik_forward_auth_yaml" {
  description = "Ready-to-apply Traefik Middleware CRD YAML configuring forwardAuth against 23pass-authd."
  value       = local.traefik_forward_auth_yaml
}

output "istio_envoy_ext_authz_yaml" {
  description = "Ready-to-apply Istio meshConfig extensionProviders snippet and AuthorizationPolicy YAML for Envoy ext_authz."
  value       = local.istio_envoy_ext_authz_yaml
}
