output "authd_sidecar" {
  description = "Deployed 23pass-authd Service endpoints and metadata."
  value       = module.pass23_k8s.authd_sidecar
}

output "proxy_ingress" {
  description = "Callback Ingress name plus NGINX, Traefik, and Istio/Envoy integration configs."
  value       = module.pass23_k8s.proxy_ingress
}
