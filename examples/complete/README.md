# Complete Example: Hardened `23pass-authd` + Proxy Ingress Wiring

Deploys both `modules/authd-sidecar` (with namespace, `PodDisruptionBudget`, and `NetworkPolicy`) and `modules/proxy-ingress` (dedicated `/__23pass/callback` Ingress + NGINX, Traefik, and Istio/Envoy snippets) via the root module.

## Usage

```bash
terraform init
terraform plan \
  -var="pass23_site_key=pk_live_..." \
  -var="existing_secret_name=pass23-authd-credentials" \
  -var='ingress_hosts=["ops.acme.com.au"]'
```
