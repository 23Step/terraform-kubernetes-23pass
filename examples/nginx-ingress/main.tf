module "authd" {
  source = "../../modules/authd-sidecar"

  namespace                   = var.namespace
  create_namespace            = true
  pass23_site_key             = var.pass23_site_key
  pass23_secret_key           = var.pass23_secret_key
  pass23_trusted_geo_provider = "edge"
  pass23_proxy_type           = "nginx"
  pass23_proxy_mode           = "nginx"
  replicas                    = 2
  enable_network_policy       = true
}

module "proxy_ingress" {
  source = "../../modules/proxy-ingress"

  namespace          = module.authd.namespace
  service_name       = module.authd.service_name
  service_port       = module.authd.callback_service_port
  hosts              = var.hosts
  ingress_class_name = "nginx"
  tls_secret_name    = var.tls_secret_name
}
