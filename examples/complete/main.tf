module "pass23_k8s" {
  source = "../.."

  enable_authd_sidecar = true
  enable_proxy_ingress = true

  name                        = "pass23-authd"
  namespace                   = var.namespace
  create_namespace            = true
  pass23_site_key             = var.pass23_site_key
  existing_secret_name        = var.existing_secret_name
  pass23_trusted_geo_provider = "edge"
  pass23_proxy_type           = "nginx"
  pass23_proxy_mode           = "nginx"
  replicas                    = 2
  enable_network_policy       = true

  ingress_hosts           = var.ingress_hosts
  ingress_class_name      = "nginx"
  ingress_tls_secret_name = var.tls_secret_name
}
