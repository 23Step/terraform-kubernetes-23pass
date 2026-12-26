# Hardened `23pass-authd` Sidecar Deployment for Kubernetes

Deploys **[`23pass-authd`](https://github.com/23Step/23pass-authd)** (`ghcr.io/23step/23pass-authd:latest`) as a hardened cluster-internal auth service for **23Pass Site Guard** behind NGINX Ingress, Traefik, Caddy, or Envoy/Istio.

## Features

- **Restricted Pod Security Standards**: `run_as_non_root = true`, `allow_privilege_escalation = false`, `read_only_root_filesystem = true`, `capabilities { drop = ["ALL"] }`, `seccomp_profile { type = "RuntimeDefault" }`, `automount_service_account_token = false`.
- **State-free secret support**: Reference an `existing_secret_name` synced by External Secrets Operator, Sealed Secrets, or the CSI Secrets Store Driver, or let the module manage a `kubernetes_secret_v1` (mutually exclusive via precondition).
- **High availability & probes**: `/readyz` readiness probe, `/healthz` liveness probe, configurable replicas/resources, and automatic `PodDisruptionBudget` when `replicas >= 2`.
- **Network isolation**: `ClusterIP` Service only, plus optional `NetworkPolicy` restricting TCP `2323` ingress strictly to your ingress controller / mesh proxy pods and restricting egress to DNS and HTTPS (excluding `169.254.169.254/32`).

## Usage

```hcl
module "authd" {
  source  = "23Step/23pass/kubernetes//modules/authd-sidecar"
  version = "~> 1.0"

  namespace            = "pass23-system"
  create_namespace     = true
  pass23_site_key      = var.pass23_site_key
  existing_secret_name = "pass23-authd-secret"

  pass23_proxy_type     = "nginx"
  pass23_proxy_mode     = "nginx"
  replicas              = 2
  enable_network_policy = true
}
```
