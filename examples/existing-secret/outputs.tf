output "auth_check_url" {
  description = "Cluster-internal auth check URL for Traefik / Caddy / Envoy."
  value       = module.authd.auth_check_url
}

output "secret_name" {
  description = "Referenced existing Kubernetes Secret name."
  value       = module.authd.secret_name
}
