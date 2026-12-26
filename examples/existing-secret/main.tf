module "authd" {
  source = "../../modules/authd-sidecar"

  namespace            = var.namespace
  create_namespace     = false
  pass23_site_key      = var.pass23_site_key
  existing_secret_name = var.existing_secret_name
  secret_key_name      = var.secret_key_name

  pass23_trusted_geo_provider = "edge"
  pass23_proxy_type           = "traefik"
  pass23_proxy_mode           = "standard"
  replicas                    = 2
}
