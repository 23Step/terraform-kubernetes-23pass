# Changelog

All notable changes to `terraform-kubernetes-23pass` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-26

### Added

- Root module composing `authd-sidecar` and `proxy-ingress` behind `enable_authd_sidecar` and `enable_proxy_ingress`.
- `modules/authd-sidecar`: Deploys hardened `ghcr.io/23step/23pass-authd:latest` on Kubernetes with optional Namespace, Secret or `existing_secret_name` (External Secrets / Sealed Secrets / CSI), Restricted PSS `securityContext`, `/readyz` and `/healthz` probes, `ClusterIP` Service, automatic `PodDisruptionBudget` when `replicas >= 2`, and optional `NetworkPolicy`.
- `modules/proxy-ingress`: Provisions a dedicated `/__23pass/callback` `kubernetes_ingress_v1` and emits ready-to-apply wiring for NGINX Ingress (`auth_request` annotations), Traefik (`Middleware` CRD YAML), and Istio/Envoy (`meshConfig.extensionProviders` + `AuthorizationPolicy` YAML).
- Standalone runnable examples under `examples/complete`, `examples/nginx-ingress`, and `examples/existing-secret`.
- GitHub Actions CI running `terraform fmt -check`, `terraform validate`, `tflint`, and OpenTofu validation.
