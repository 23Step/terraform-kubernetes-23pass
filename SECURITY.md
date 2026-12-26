# Security Policy

## Reporting a Vulnerability

If you discover a security issue in `terraform-kubernetes-23pass`, please report it privately rather than opening a public GitHub issue:

- **Email**: security@23step.com
- **Security Advisory**: Use GitHub's private vulnerability reporting on `23Step/terraform-kubernetes-23pass`

Please include reproduction steps, affected module path/version, and potential impact. We aim to acknowledge reports within 2 business days.

## Security Design Principles

- **Restricted Pod Security Standard**: `modules/authd-sidecar` enforces `run_as_non_root = true`, `allow_privilege_escalation = false`, `read_only_root_filesystem = true`, `capabilities { drop = ["ALL"] }`, `seccomp_profile { type = "RuntimeDefault" }`, and `automount_service_account_token = false`.
- **State-free secret support**: Pass `existing_secret_name` (from External Secrets Operator, Sealed Secrets, or Kubernetes Secrets Store CSI Driver) so `PASS23_SECRET_KEY` never enters Terraform state.
- **Cluster-internal exposure**: `23pass-authd` is exposed strictly via a `ClusterIP` Service (`port 2323`), never `LoadBalancer` or `NodePort`, with optional `NetworkPolicy` restricting TCP `2323` ingress strictly to your ingress controller or service mesh proxy pods.
- **Locked proxy mode & spoof stripping**: `PASS23_LOCK_PROXY_MODE` is pinned to `"true"`, and `modules/proxy-ingress` generates spoof-safe NGINX, Traefik, and Istio/Envoy configurations.

## Testing & CI Security

- **Zero-secret fork-safe CI (`.github/workflows/ci.yml`)**: Runs exclusively on `push` (`main` / `v*` tags) and `pull_request` (never `pull_request_target`) with `permissions: { contents: read }`, `persist-credentials: false`, and zero cloud or registry secrets. Executes `terraform fmt`, `terraform validate`, `tflint`, `terraform test`, `tofu test`, and an ephemeral real Kubernetes (`kind`) cluster E2E job (`e2e-kind-cluster`) verifying Restricted PSS enforcement, live `23pass-authd` HTTP gating, zero drift, and clean destroy.
- **Supply-chain hardening**: Every GitHub Action in `.github/workflows/` is pinned to an immutable full commit SHA rather than floating version tags, and workflows never interpolate untrusted expressions directly inside shell `run:` scripts.
