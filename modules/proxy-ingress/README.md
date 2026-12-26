# Kubernetes Proxy & Ingress Wiring for 23Pass Site Guard

Wires **NGINX Ingress Controller**, **Traefik**, or **Istio / Envoy** to a deployed `23pass-authd` Service with zero application code changes:

1. Provisions an optional `kubernetes_ingress_v1` routing `/__23pass/callback` directly to `23pass-authd` for each protected host (for offline `ML-DSA-87` cookie sealing, `X-23Pass-Token` exchange, and 23Pass Dashboard probes).
2. Emits ready-to-apply configurations for all 3 Kubernetes proxy ecosystems:
   - `nginx_ingress_annotations` — drop onto your protected application Ingress
   - `traefik_forward_auth_yaml` — apply as a Traefik `Middleware` CRD (`traefik.io/v1alpha1`)
   - `istio_envoy_ext_authz_yaml` — apply to Istio `meshConfig.extensionProviders` + `AuthorizationPolicy` (`CUSTOM` action)

## Usage

```hcl
module "proxy_ingress" {
  source  = "23Step/23pass/kubernetes//modules/proxy-ingress"
  version = "~> 1.0"

  namespace          = module.authd.namespace
  service_name       = module.authd.service_name
  service_port       = module.authd.callback_service_port
  hosts              = ["ops.acme.com.au"]
  ingress_class_name = "nginx"
  tls_secret_name    = "ops-acme-tls"
}
```
