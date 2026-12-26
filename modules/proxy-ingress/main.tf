locals {
  service_dns_name     = "${var.service_name}.${var.namespace}.svc.cluster.local"
  auth_check_url       = "http://${local.service_dns_name}:${var.service_port}/check"
  nginx_auth_check_url = "http://${local.service_dns_name}:${var.service_port}/_23pass_auth_nginx"

  common_labels = merge(
    {
      "app.kubernetes.io/name"       = "23pass-authd"
      "app.kubernetes.io/component"  = "callback-ingress"
      "app.kubernetes.io/part-of"    = "23pass-site-guard"
      "app.kubernetes.io/managed-by" = "terraform"
    },
    var.labels,
  )

  response_headers = [
    "X-23Pass-Verified",
    "X-23Pass-Decision",
    "X-23Pass-User-Id",
    "X-23Pass-Lane",
    "X-23Pass-Strength",
    "X-23Pass-Hardware-Key",
    "X-23Pass-Country",
    "X-23Pass-Route",
    "X-23Pass-Break-Glass",
    "X-23Pass-Monitor-Would-Gate",
    "X-23Pass-Fail-Open",
    "X-23Pass-Fail-Open-Reason",
  ]

  nginx_ingress_annotations = {
    "nginx.ingress.kubernetes.io/auth-url"              = local.nginx_auth_check_url
    "nginx.ingress.kubernetes.io/auth-method"           = "GET"
    "nginx.ingress.kubernetes.io/auth-response-headers" = join(", ", local.response_headers)
    "nginx.ingress.kubernetes.io/auth-snippet"          = <<-EOT
      proxy_set_header X-Original-URI $request_uri;
      proxy_set_header X-Original-Method $request_method;
      proxy_set_header X-Forwarded-Uri "";
      proxy_set_header X-Forwarded-Method "";
      proxy_set_header X-23Pass-Origin-Secret "";
    EOT
    "nginx.ingress.kubernetes.io/configuration-snippet" = <<-EOT
      # Strip any client-spoofed X-23Pass-* headers before forwarding to upstream.
      # For browser 302 redirects on 401 responses, pair with X-23Pass-Redirect and
      # mirror X-23Pass-Set-Cookie-State / X-23Pass-Clear-Cookie-* headers to Set-Cookie.
      proxy_set_header X-23Pass-Origin-Secret "";
      proxy_set_header X-23Pass-Break-Glass-Code "";
    EOT
  }

  traefik_forward_auth_yaml = <<-EOT
    apiVersion: traefik.io/v1alpha1
    kind: Middleware
    metadata:
      name: ${var.name}-forward-auth
      namespace: ${var.namespace}
    spec:
      forwardAuth:
        address: ${local.auth_check_url}
        trustForwardHeader: true
        authResponseHeaders:
    ${join("\n", [for h in local.response_headers : "      - ${h}"])}
  EOT

  istio_selector_yaml = join(
    "\n",
    [for k, v in var.istio_workload_selector : "      ${k}: ${v}"],
  )

  istio_envoy_ext_authz_yaml = <<-EOT
    # 1. Add to Istio meshConfig (e.g. istio ConfigMap in istio-system):
    # extensionProviders:
    #   - name: ${var.istio_provider_name}
    #     envoyExtAuthzHttp:
    #       service: ${local.service_dns_name}
    #       port: ${var.service_port}
    #       pathPrefix: /check
    #       includeRequestHeadersInCheck:
    #         - cookie
    #         - authorization
    #         - x-23pass-token
    #         - accept
    #         - sec-fetch-mode
    #         - cf-ipcountry
    #         - cf-connecting-ip
    #         - x-forwarded-host
    #         - x-forwarded-proto
    #       headersToUpstreamOnAllow:
    #         - x-23pass-*
    #       headersToDownstreamOnDeny:
    #         - location
    #         - set-cookie
    #         - cache-control
    #         - content-type
    # ---
    # 2. Apply AuthorizationPolicy (exclude /__23pass/callback and route it directly to ${var.service_name}:${var.service_port}):
    apiVersion: security.istio.io/v1
    kind: AuthorizationPolicy
    metadata:
      name: ${var.name}-ext-authz
      namespace: ${var.istio_target_namespace}
    spec:
      selector:
        matchLabels:
    ${local.istio_selector_yaml}
      action: CUSTOM
      provider:
        name: ${var.istio_provider_name}
      rules:
        - to:
            - operation:
                notPaths:
                  - /__23pass/callback
  EOT
}

# Routes /__23pass/callback directly to 23pass-authd without auth-url gating so
# callback cookie sealing, X-23Pass-Token exchange, and Dashboard health probes succeed.
resource "kubernetes_ingress_v1" "callback" {
  count = var.create_callback_ingress && length(var.hosts) > 0 ? 1 : 0

  metadata {
    name        = var.name
    namespace   = var.namespace
    labels      = local.common_labels
    annotations = var.ingress_annotations
  }

  spec {
    ingress_class_name = var.ingress_class_name

    dynamic "tls" {
      for_each = var.tls_secret_name != null && var.tls_secret_name != "" ? [1] : []
      content {
        hosts       = var.hosts
        secret_name = var.tls_secret_name
      }
    }

    dynamic "rule" {
      for_each = var.hosts
      content {
        host = rule.value

        http {
          path {
            path      = "/__23pass/callback"
            path_type = "Exact"

            backend {
              service {
                name = var.service_name
                port {
                  number = var.service_port
                }
              }
            }
          }
        }
      }
    }
  }
}
