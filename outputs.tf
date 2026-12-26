output "authd_sidecar" {
  description = "Outputs from the authd-sidecar submodule (null when enable_authd_sidecar = false)."
  value = var.enable_authd_sidecar ? {
    namespace             = module.authd_sidecar[0].namespace
    service_name          = module.authd_sidecar[0].service_name
    service_dns_name      = module.authd_sidecar[0].service_dns_name
    auth_check_url        = module.authd_sidecar[0].auth_check_url
    nginx_auth_check_url  = module.authd_sidecar[0].nginx_auth_check_url
    callback_service_port = module.authd_sidecar[0].callback_service_port
    secret_name           = module.authd_sidecar[0].secret_name
  } : null
}

output "proxy_ingress" {
  description = "Outputs from the proxy-ingress submodule (null when enable_proxy_ingress = false)."
  value = var.enable_proxy_ingress ? {
    callback_ingress_name      = module.proxy_ingress[0].callback_ingress_name
    nginx_ingress_annotations  = module.proxy_ingress[0].nginx_ingress_annotations
    traefik_forward_auth_yaml  = module.proxy_ingress[0].traefik_forward_auth_yaml
    istio_envoy_ext_authz_yaml = module.proxy_ingress[0].istio_envoy_ext_authz_yaml
  } : null
}
