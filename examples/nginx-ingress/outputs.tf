output "nginx_auth_check_url" {
  description = "Dedicated NGINX auth_request subrequest URL."
  value       = module.authd.nginx_auth_check_url
}

output "nginx_ingress_annotations" {
  description = "Annotations to merge onto your protected application Kubernetes Ingress."
  value       = module.proxy_ingress.nginx_ingress_annotations
}
