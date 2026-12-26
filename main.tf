module "authd_sidecar" {
  source = "./modules/authd-sidecar"
  count  = var.enable_authd_sidecar ? 1 : 0

  name                        = var.name
  namespace                   = var.namespace
  create_namespace            = var.create_namespace
  labels                      = var.labels
  pass23_site_key             = var.pass23_site_key
  pass23_secret_key           = var.pass23_secret_key
  existing_secret_name        = var.existing_secret_name
  secret_key_name             = var.secret_key_name
  pass23_auth_origin          = var.pass23_auth_origin
  pass23_trusted_geo_provider = var.pass23_trusted_geo_provider
  pass23_proxy_type           = var.pass23_proxy_type
  pass23_proxy_mode           = var.pass23_proxy_mode
  pass23_trusted_proxy_hops   = var.pass23_trusted_proxy_hops
  pass23_default_hostname     = var.pass23_default_hostname
  image                       = var.image
  image_pull_policy           = var.image_pull_policy
  image_pull_secrets          = var.image_pull_secrets
  port                        = var.port
  replicas                    = var.replicas
  run_as_user                 = var.run_as_user
  run_as_group                = var.run_as_group
  fs_group                    = var.fs_group
  cpu_request                 = var.cpu_request
  memory_request              = var.memory_request
  cpu_limit                   = var.cpu_limit
  memory_limit                = var.memory_limit
  enable_pdb                  = var.enable_pdb
  pdb_min_available           = var.pdb_min_available
  enable_network_policy       = var.enable_network_policy
  allowed_ingress_sources     = var.allowed_ingress_sources
  egress_https_cidrs          = var.egress_https_cidrs
}

module "proxy_ingress" {
  source = "./modules/proxy-ingress"
  count  = var.enable_proxy_ingress ? 1 : 0

  name                    = coalesce(var.ingress_name, "${var.name}-callback")
  namespace               = var.enable_authd_sidecar ? module.authd_sidecar[0].namespace : var.namespace
  service_name            = var.enable_authd_sidecar ? module.authd_sidecar[0].service_name : coalesce(var.ingress_service_name, var.name)
  service_port            = var.enable_authd_sidecar ? module.authd_sidecar[0].callback_service_port : var.port
  hosts                   = var.ingress_hosts
  create_callback_ingress = var.create_callback_ingress
  ingress_class_name      = var.ingress_class_name
  tls_secret_name         = var.ingress_tls_secret_name
  ingress_annotations     = var.ingress_annotations
  labels                  = var.labels
  istio_provider_name     = var.istio_provider_name
  istio_target_namespace  = var.istio_target_namespace
  istio_workload_selector = var.istio_workload_selector
}
