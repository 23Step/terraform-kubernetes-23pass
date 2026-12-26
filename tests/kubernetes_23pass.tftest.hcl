mock_provider "kubernetes" {}

run "root_both_disabled" {
  command = apply

  variables {
    enable_authd_sidecar = false
    enable_proxy_ingress = false
  }

  assert {
    condition     = output.authd_sidecar == null
    error_message = "authd_sidecar output must be null when enable_authd_sidecar = false."
  }

  assert {
    condition     = output.proxy_ingress == null
    error_message = "proxy_ingress output must be null when enable_proxy_ingress = false."
  }
}

run "root_full_composition" {
  command = apply

  variables {
    enable_authd_sidecar    = true
    enable_proxy_ingress    = true
    name                    = "pass23-authd"
    namespace               = "pass23-system"
    create_namespace        = true
    pass23_site_key         = "pk_test_k8s_root_e2e"
    pass23_secret_key       = "sk_test_k8s_root_secret_0123456789"
    replicas                = 2
    enable_network_policy   = true
    ingress_hosts           = ["ops.acme.com.au", "admin.acme.com.au"]
    ingress_class_name      = "nginx"
    ingress_tls_secret_name = "acme-wildcard-tls"
  }

  assert {
    condition     = output.authd_sidecar != null
    error_message = "authd_sidecar output must be populated when enable_authd_sidecar = true."
  }

  assert {
    condition     = output.authd_sidecar.namespace == "pass23-system"
    error_message = "authd_sidecar.namespace must match var.namespace."
  }

  assert {
    condition     = output.authd_sidecar.service_dns_name == "pass23-authd.pass23-system.svc.cluster.local"
    error_message = "authd_sidecar.service_dns_name must use cluster-internal FQDN."
  }

  assert {
    condition     = output.authd_sidecar.auth_check_url == "http://pass23-authd.pass23-system.svc.cluster.local:2323/check"
    error_message = "authd_sidecar.auth_check_url must target /check on port 2323."
  }

  assert {
    condition     = output.authd_sidecar.nginx_auth_check_url == "http://pass23-authd.pass23-system.svc.cluster.local:2323/_23pass_auth_nginx"
    error_message = "authd_sidecar.nginx_auth_check_url must target /_23pass_auth_nginx on port 2323."
  }

  assert {
    condition     = output.authd_sidecar.secret_name == "pass23-authd-credentials"
    error_message = "Managed Kubernetes Secret must be named <name>-credentials."
  }

  assert {
    condition     = output.proxy_ingress != null
    error_message = "proxy_ingress output must be populated when enable_proxy_ingress = true."
  }

  assert {
    condition     = output.proxy_ingress.callback_ingress_name == "pass23-authd-callback"
    error_message = "Default callback Ingress name must be <name>-callback."
  }

  assert {
    condition     = output.proxy_ingress.nginx_ingress_annotations["nginx.ingress.kubernetes.io/auth-url"] == "http://pass23-authd.pass23-system.svc.cluster.local:2323/_23pass_auth_nginx"
    error_message = "NGINX auth-url annotation must wire to authd_sidecar nginx_auth_check_url."
  }

  assert {
    condition     = strcontains(output.proxy_ingress.traefik_forward_auth_yaml, "kind: Middleware")
    error_message = "Traefik output must emit a Traefik Middleware manifest."
  }

  assert {
    condition     = strcontains(output.proxy_ingress.istio_envoy_ext_authz_yaml, "kind: AuthorizationPolicy")
    error_message = "Istio output must emit an Istio AuthorizationPolicy manifest."
  }
}

run "authd_sidecar_restricted_pss_pdb_and_network_policy" {
  command = apply

  module {
    source = "./modules/authd-sidecar"
  }

  variables {
    name                    = "pass23-authd"
    namespace               = "pass23-restricted"
    create_namespace        = true
    pass23_site_key         = "pk_live_k8s_hardened"
    pass23_secret_key       = "sk_live_k8s_hardened_0123456789"
    pass23_default_hostname = "app.acme.com.au"
    replicas                = 2
    enable_network_policy   = true
  }

  assert {
    condition     = length(kubernetes_namespace_v1.this) == 1
    error_message = "Namespace must be created when create_namespace = true."
  }

  assert {
    condition     = length(kubernetes_secret_v1.this) == 1
    error_message = "Managed Secret must be created when pass23_secret_key is set."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].automount_service_account_token == false
    error_message = "Pod spec must disable automount_service_account_token."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].security_context[0].run_as_non_root == true
    error_message = "Pod securityContext must enforce run_as_non_root = true."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].security_context[0].seccomp_profile[0].type == "RuntimeDefault"
    error_message = "Pod securityContext must set RuntimeDefault seccompProfile."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].security_context[0].run_as_non_root == true
    error_message = "Container securityContext must enforce run_as_non_root = true."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].security_context[0].allow_privilege_escalation == false
    error_message = "Container securityContext must enforce allow_privilege_escalation = false."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].security_context[0].read_only_root_filesystem == true
    error_message = "Container securityContext must enforce read_only_root_filesystem = true."
  }

  assert {
    condition     = contains(kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].security_context[0].capabilities[0].drop, "ALL")
    error_message = "Container securityContext must drop ALL Linux capabilities."
  }

  assert {
    condition     = kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].security_context[0].seccomp_profile[0].type == "RuntimeDefault"
    error_message = "Container securityContext must enforce RuntimeDefault seccompProfile."
  }

  assert {
    condition     = one([for e in kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].env : e.value if e.name == "PASS23_LOCK_PROXY_MODE"]) == "true"
    error_message = "PASS23_LOCK_PROXY_MODE must be pinned to true."
  }

  assert {
    condition     = one([for e in kubernetes_deployment_v1.this.spec[0].template[0].spec[0].container[0].env : e.value if e.name == "PASS23_DEFAULT_HOSTNAME"]) == "app.acme.com.au"
    error_message = "PASS23_DEFAULT_HOSTNAME must be wired when pass23_default_hostname is set."
  }

  assert {
    condition     = kubernetes_service_v1.this.spec[0].type == "ClusterIP"
    error_message = "23pass-authd Service must strictly use ClusterIP."
  }

  assert {
    condition     = length(kubernetes_pod_disruption_budget_v1.this) == 1
    error_message = "PodDisruptionBudget must be created automatically when replicas >= 2."
  }

  assert {
    condition     = length(kubernetes_network_policy_v1.this) == 1
    error_message = "NetworkPolicy must be created when enable_network_policy = true."
  }

  assert {
    condition     = contains(kubernetes_network_policy_v1.this[0].spec[0].policy_types, "Ingress") && contains(kubernetes_network_policy_v1.this[0].spec[0].policy_types, "Egress")
    error_message = "NetworkPolicy must enforce both Ingress and Egress."
  }

  assert {
    condition     = contains(kubernetes_network_policy_v1.this[0].spec[0].egress[1].to[0].ip_block[0].except, "169.254.169.254/32")
    error_message = "NetworkPolicy HTTPS egress must explicitly exclude cloud metadata CIDR 169.254.169.254/32."
  }
}

run "authd_sidecar_existing_secret_single_replica" {
  command = apply

  module {
    source = "./modules/authd-sidecar"
  }

  variables {
    namespace             = "pass23-eso"
    create_namespace      = false
    pass23_site_key       = "pk_live_k8s_eso"
    existing_secret_name  = "eso-pass23-secret"
    secret_key_name       = "SECRET_KEY"
    replicas              = 1
    enable_network_policy = false
  }

  assert {
    condition     = length(kubernetes_namespace_v1.this) == 0
    error_message = "Namespace must not be created when create_namespace = false."
  }

  assert {
    condition     = length(kubernetes_secret_v1.this) == 0
    error_message = "Managed Secret must not be created when existing_secret_name is provided."
  }

  assert {
    condition     = output.secret_name == "eso-pass23-secret"
    error_message = "secret_name output must reference existing_secret_name."
  }

  assert {
    condition     = length(kubernetes_pod_disruption_budget_v1.this) == 0
    error_message = "PodDisruptionBudget must not be created when replicas = 1 and enable_pdb = null."
  }

  assert {
    condition     = length(kubernetes_network_policy_v1.this) == 0
    error_message = "NetworkPolicy must not be created when enable_network_policy = false."
  }
}

run "authd_sidecar_rejects_both_managed_and_existing_secret" {
  command = plan

  module {
    source = "./modules/authd-sidecar"
  }

  variables {
    pass23_site_key      = "pk_test_k8s_conflict"
    pass23_secret_key    = "sk_test_k8s_conflict"
    existing_secret_name = "eso-pass23-secret"
  }

  expect_failures = [
    kubernetes_deployment_v1.this,
  ]
}

run "authd_sidecar_rejects_missing_secret" {
  command = plan

  module {
    source = "./modules/authd-sidecar"
  }

  variables {
    pass23_site_key = "pk_test_k8s_missing"
  }

  expect_failures = [
    kubernetes_secret_v1.this,
  ]
}

run "authd_sidecar_rejects_insecure_auth_origin" {
  command = plan

  module {
    source = "./modules/authd-sidecar"
  }

  variables {
    pass23_site_key    = "pk_test_k8s_http"
    pass23_secret_key  = "sk_test_k8s_http"
    pass23_auth_origin = "http://auth.example.com"
  }

  expect_failures = [
    var.pass23_auth_origin,
  ]
}

run "proxy_ingress_callback_and_snippets" {
  command = apply

  module {
    source = "./modules/proxy-ingress"
  }

  variables {
    name                    = "pass23-authd-callback"
    namespace               = "pass23-system"
    service_name            = "pass23-authd"
    service_port            = 2323
    hosts                   = ["ops.acme.com.au"]
    create_callback_ingress = true
    ingress_class_name      = "nginx"
    tls_secret_name         = "ops-acme-tls"
  }

  assert {
    condition     = length(kubernetes_ingress_v1.callback) == 1
    error_message = "Callback Ingress must be created when create_callback_ingress = true and hosts is non-empty."
  }

  assert {
    condition     = kubernetes_ingress_v1.callback[0].spec[0].ingress_class_name == "nginx"
    error_message = "Callback Ingress must use configured ingress_class_name."
  }

  assert {
    condition     = kubernetes_ingress_v1.callback[0].spec[0].rule[0].host == "ops.acme.com.au"
    error_message = "Callback Ingress rule must match configured host."
  }

  assert {
    condition     = kubernetes_ingress_v1.callback[0].spec[0].rule[0].http[0].path[0].path == "/__23pass/callback"
    error_message = "Callback Ingress must route exact /__23pass/callback path."
  }

  assert {
    condition     = kubernetes_ingress_v1.callback[0].spec[0].rule[0].http[0].path[0].path_type == "Exact"
    error_message = "Callback Ingress path_type must be Exact."
  }

  assert {
    condition     = kubernetes_ingress_v1.callback[0].spec[0].tls[0].secret_name == "ops-acme-tls"
    error_message = "Callback Ingress TLS secret must match tls_secret_name."
  }

  assert {
    condition     = output.nginx_ingress_annotations["nginx.ingress.kubernetes.io/auth-url"] == "http://pass23-authd.pass23-system.svc.cluster.local:2323/_23pass_auth_nginx"
    error_message = "NGINX auth-url must target /_23pass_auth_nginx."
  }

  assert {
    condition     = strcontains(output.nginx_ingress_annotations["nginx.ingress.kubernetes.io/auth-snippet"], "X-Original-URI")
    error_message = "NGINX auth-snippet must forward X-Original-URI."
  }

  assert {
    condition     = strcontains(output.traefik_forward_auth_yaml, "address: http://pass23-authd.pass23-system.svc.cluster.local:2323/check")
    error_message = "Traefik forwardAuth YAML must point to /check."
  }

  assert {
    condition     = strcontains(output.istio_envoy_ext_authz_yaml, "envoyExtAuthzHttp:") && strcontains(output.istio_envoy_ext_authz_yaml, "/__23pass/callback")
    error_message = "Istio/Envoy YAML must include envoyExtAuthzHttp provider and exclude /__23pass/callback."
  }
}

run "proxy_ingress_disabled_callback_resource" {
  command = apply

  module {
    source = "./modules/proxy-ingress"
  }

  variables {
    namespace               = "pass23-system"
    service_name            = "pass23-authd"
    hosts                   = ["ops.acme.com.au"]
    create_callback_ingress = false
  }

  assert {
    condition     = length(kubernetes_ingress_v1.callback) == 0
    error_message = "Callback Ingress must not be created when create_callback_ingress = false."
  }

  assert {
    condition     = output.callback_ingress_name == null
    error_message = "callback_ingress_name output must be null when Ingress is not created."
  }
}
