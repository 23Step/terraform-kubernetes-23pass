# Terraform & OpenTofu Module: Kubernetes for 23Pass Site Guard

[![CI](https://github.com/23Step/terraform-kubernetes-23pass/actions/workflows/ci.yml/badge.svg)](https://github.com/23Step/terraform-kubernetes-23pass/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Official **Terraform** and **OpenTofu** module for deploying **[23Pass™ Site Guard](https://23pass.com.au/site-guard)** (Zero-Code Route Guard via `23pass-authd`) on **Kubernetes** (`hashicorp/kubernetes` v2.30+ / v3.x) — compatible with EKS, AKS, GKE, k3s, and self-managed clusters behind **NGINX Ingress**, **Traefik**, or **Envoy / Istio**.

> **Scope:** This module covers **Site Guard (Zero-Code Route Guard)** in Kubernetes clusters — protecting any in-cluster web app, admin portal, or API (Grafana, Jenkins, Argo CD, internal portals, legacy monoliths) with zero application code changes. For workforce SSO and 3FA IdP configuration, see the IdP modules (`azuread`, `okta`, `auth0`, `keycloak`, `pingone`) in the companion table below.

## Submodules

| Module | Registry Source | What It Provisions |
| --- | --- | --- |
| **Root (all-in-one)** | `23Step/23pass/kubernetes` | Composes `authd-sidecar` and `proxy-ingress` behind `enable_authd_sidecar` and `enable_proxy_ingress` |
| **Authd Sidecar** | `23Step/23pass/kubernetes//modules/authd-sidecar` | Hardened `23pass-authd` Deployment (Restricted PSS `securityContext`), optional Namespace, Secret or `existing_secret_name` (ESO/Sealed Secrets/CSI), `ClusterIP` Service, automatic `PodDisruptionBudget`, and optional `NetworkPolicy` |
| **Proxy Ingress Wiring** | `23Step/23pass/kubernetes//modules/proxy-ingress` | Dedicated `/__23pass/callback` `kubernetes_ingress_v1` plus ready-to-apply outputs for **NGINX Ingress annotations**, **Traefik `Middleware` YAML**, and **Istio / Envoy `ext_authz` YAML** |

## Quick Start

### 1. Hardened `23pass-authd` Deployment with External Secrets Operator

```hcl
module "authd" {
  source  = "23Step/23pass/kubernetes//modules/authd-sidecar"
  version = "~> 1.0"

  namespace            = "pass23-system"
  create_namespace     = true
  pass23_site_key      = var.pass23_site_key
  existing_secret_name = "pass23-authd-credentials" # synced by ESO / Sealed Secrets / CSI

  pass23_trusted_geo_provider = "edge"
  pass23_proxy_type           = "nginx"
  pass23_proxy_mode           = "nginx"
  replicas                    = 2
  enable_network_policy       = true
}
```

### 2. Zero-Code Ingress Wiring (NGINX, Traefik, or Istio/Envoy)

```hcl
module "proxy_ingress" {
  source  = "23Step/23pass/kubernetes//modules/proxy-ingress"
  version = "~> 1.0"

  namespace          = module.authd.namespace
  service_name       = module.authd.service_name
  service_port       = module.authd.callback_service_port
  hosts              = ["ops.acme.com.au", "admin.acme.com.au"]
  ingress_class_name = "nginx"
  tls_secret_name    = "acme-wildcard-tls"
}

# Attach module.proxy_ingress.nginx_ingress_annotations to your protected app Ingress,
# or apply module.proxy_ingress.traefik_forward_auth_yaml / istio_envoy_ext_authz_yaml.
```

## Security Highlights

- **Pod Security Standards (Restricted)**: Sets `run_as_non_root = true`, `allow_privilege_escalation = false`, `read_only_root_filesystem = true`, `capabilities { drop = ["ALL"] }`, `seccomp_profile { type = "RuntimeDefault" }`, and `automount_service_account_token = false`.
- **Zero secrets in Terraform state**: Reference an `existing_secret_name` managed by External Secrets Operator, Sealed Secrets, or the Secrets Store CSI Driver.
- **High availability**: Automatically provisions a `PodDisruptionBudget` (`min_available = "1"`) when `replicas >= 2`.
- **Strict network isolation**: Exposes `23pass-authd` only via `ClusterIP` on port `2323`, with optional `NetworkPolicy` limiting TCP `2323` ingress strictly to ingress-controller / mesh proxy namespaces & pods and blocking cloud metadata egress (`169.254.169.254/32`).
- **Locked proxy mode**: Always sets `PASS23_LOCK_PROXY_MODE = "true"` to prevent untrusted `?mode=` overrides.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` / `tofu` | `>= 1.6.0` |
| `hashicorp/kubernetes` | `>= 2.30.0, < 4.0.0` |

## Examples

- [`examples/complete`](examples/complete) — Full deployment composing `authd-sidecar` and `proxy-ingress` via the root module
- [`examples/nginx-ingress`](examples/nginx-ingress) — NGINX Ingress Controller setup with `NetworkPolicy`, callback Ingress, and `auth_request` annotations
- [`examples/existing-secret`](examples/existing-secret) — State-free secret setup using an `existing_secret_name` synced by External Secrets Operator / Sealed Secrets

## Testing & CI Security

- **Local unit & contract tests**: Run `terraform init -backend=false && terraform test` (or `tofu test`) to verify root toggles, Restricted PSS pod/container security contexts, secret mutual exclusion, automatic PDB creation, `NetworkPolicy` metadata egress blocking, and NGINX/Traefik/Istio outputs via inline mocked providers.
- **Fork-safe CI + real `kind` cluster E2E (`.github/workflows/ci.yml`)**: Runs on `push` and `pull_request` with zero secrets, read-only `contents: read` permissions, `persist-credentials: false`, and full commit SHA-pinned Actions. Spins up an ephemeral `kind` cluster, deploys an in-cluster TLS mock 23Pass policy server, runs a real `terraform apply`, verifies Restricted PSS + live `/healthz`, `/readyz`, `/check`, `/_23pass_auth_nginx` enforcement and spoofed header stripping, checks zero drift (`terraform plan -detailed-exitcode`), and runs `terraform destroy`.

## 23Step Official Terraform & OpenTofu Modules

| Repository | Registry Source | Site Guard (Route Guard) | 3FA Login & Enterprise SSO |
| --- | --- | --- | --- |
| [`23Step/terraform-azuread-23pass`](https://github.com/23Step/terraform-azuread-23pass) | `23Step/23pass/azuread` | — *(see `azurerm`)* | Entra ID EAM 3FA/4FA, secretless WIF/SAML SSO, 9 App Roles, My Apps tiles, Conditional Access |
| [`23Step/terraform-cloudflare-23pass`](https://github.com/23Step/terraform-cloudflare-23pass) | `23Step/23pass/cloudflare` | Customer-owned Edge Worker (`@23pass/node`) + custom domains / routes | Cloudflare Zero Trust Access OIDC IdP (`pkce_enabled = true`) + policies & apps |
| [`23Step/terraform-aws-23pass`](https://github.com/23Step/terraform-aws-23pass) | `23Step/23pass/aws` | ECS Fargate `23pass-authd` proxy sidecar + Secrets Manager | AWS Cognito User Pool OIDC IdP + app client |
| [`23Step/terraform-google-23pass`](https://github.com/23Step/terraform-google-23pass) | `23Step/23pass/google` | Sydney Cloud Run v2 `23pass-authd` sidecar/service + Secret Manager | GCP Identity Platform / Firebase Auth OIDC IdP |
| [`23Step/terraform-azurerm-23pass`](https://github.com/23Step/terraform-azurerm-23pass) | `23Step/23pass/azurerm` | Azure Container Apps `23pass-authd` sidecar + Key Vault | — *(see `azuread`)* |
| [`23Step/terraform-kubernetes-23pass`](https://github.com/23Step/terraform-kubernetes-23pass) | `23Step/23pass/kubernetes` | Hardened `23pass-authd` Deployment, Service, PDB, NetworkPolicy + NGINX/Traefik/Envoy-Istio wiring | — |
| [`23Step/terraform-okta-23pass`](https://github.com/23Step/terraform-okta-23pass) | `23Step/23pass/okta` | — | Okta OIDC/SAML Dashboard SSO, 9 RBAC groups, bookmark tiles + upstream OIDC 3FA IdP & discovery routing |
| [`23Step/terraform-auth0-23pass`](https://github.com/23Step/terraform-auth0-23pass) | `23Step/23pass/auth0` | — | Auth0 Enterprise OIDC connection + Node 22 Post-Login Action enforcing `kyc_strength`, country & FIDO2 hardware keys |
| [`23Step/terraform-keycloak-23pass`](https://github.com/23Step/terraform-keycloak-23pass) | `23Step/23pass/keycloak` | — | Keycloak (`keycloak/keycloak`) OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream OIDC broker with claim mappers |
| [`23Step/terraform-pingone-23pass`](https://github.com/23Step/terraform-pingone-23pass) | `23Step/23pass/pingone` | — | PingOne OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream external OIDC 3FA IdP |

## Security & License

- See [SECURITY.md](SECURITY.md) for responsible disclosure.
- Licensed under the [MIT License](LICENSE).
