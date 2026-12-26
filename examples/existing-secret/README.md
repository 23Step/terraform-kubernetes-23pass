# Existing Secret Example (External Secrets Operator / Sealed Secrets / CSI)

Deploys `modules/authd-sidecar` referencing a pre-existing Kubernetes Secret (`existing_secret_name`) managed by External Secrets Operator, Bitnami Sealed Secrets, or the Secrets Store CSI Driver so `PASS23_SECRET_KEY` never enters Terraform state.

## Usage

```bash
terraform init
terraform plan \
  -var="namespace=pass23-system" \
  -var="pass23_site_key=pk_live_..." \
  -var="existing_secret_name=pass23-authd-eso-secret"
```
