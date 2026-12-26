# NGINX Ingress Controller Example

Deploys `23pass-authd` in NGINX `auth_request` mode (`PASS23_PROXY_TYPE = "nginx"`, `PASS23_PROXY_MODE = "nginx"`) with a `NetworkPolicy` restricted to `ingress-nginx`, a `/__23pass/callback` Ingress, and ready-to-merge `nginx_ingress_annotations`.

## Usage

```bash
terraform init
terraform plan \
  -var="pass23_site_key=pk_live_..." \
  -var="pass23_secret_key=sk_live_..." \
  -var='hosts=["grafana.acme.com.au"]'
```
