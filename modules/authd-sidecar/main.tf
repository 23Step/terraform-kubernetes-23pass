locals {
  effective_namespace = var.create_namespace ? kubernetes_namespace_v1.this[0].metadata[0].name : var.namespace

  has_direct_secret   = var.pass23_secret_key != null && var.pass23_secret_key != ""
  has_existing_secret = var.existing_secret_name != null && var.existing_secret_name != ""
  create_secret       = !local.has_existing_secret

  effective_secret_name = local.create_secret ? kubernetes_secret_v1.this[0].metadata[0].name : var.existing_secret_name
  create_pdb            = var.enable_pdb != null ? var.enable_pdb : var.replicas >= 2

  selector_labels = {
    "app.kubernetes.io/name"      = "23pass-authd"
    "app.kubernetes.io/instance"  = var.name
    "app.kubernetes.io/component" = "auth-sidecar"
  }

  common_labels = merge(
    local.selector_labels,
    {
      "app.kubernetes.io/part-of"    = "23pass-site-guard"
      "app.kubernetes.io/managed-by" = "terraform"
    },
    var.labels,
  )

  service_dns_name = "${kubernetes_service_v1.this.metadata[0].name}.${local.effective_namespace}.svc.cluster.local"
}

resource "kubernetes_namespace_v1" "this" {
  count = var.create_namespace ? 1 : 0

  metadata {
    name   = var.namespace
    labels = local.common_labels
  }
}

resource "kubernetes_secret_v1" "this" {
  count = local.create_secret ? 1 : 0

  metadata {
    name      = "${var.name}-credentials"
    namespace = local.effective_namespace
    labels    = local.common_labels
  }

  type = "Opaque"

  data = {
    (var.secret_key_name) = var.pass23_secret_key
  }

  lifecycle {
    precondition {
      condition     = local.has_direct_secret
      error_message = "pass23_secret_key must be provided when existing_secret_name is not set."
    }
  }
}

resource "kubernetes_deployment_v1" "this" {
  metadata {
    name      = var.name
    namespace = local.effective_namespace
    labels    = local.common_labels
  }

  spec {
    replicas = var.replicas

    selector {
      match_labels = local.selector_labels
    }

    template {
      metadata {
        labels = local.common_labels
      }

      spec {
        automount_service_account_token = false

        dynamic "image_pull_secrets" {
          for_each = var.image_pull_secrets
          content {
            name = image_pull_secrets.value
          }
        }

        security_context {
          run_as_non_root = true
          run_as_user     = var.run_as_user
          run_as_group    = var.run_as_group
          fs_group        = var.fs_group

          seccomp_profile {
            type = "RuntimeDefault"
          }
        }

        container {
          name              = "pass23-authd"
          image             = var.image
          image_pull_policy = var.image_pull_policy

          port {
            name           = "http"
            container_port = var.port
            protocol       = "TCP"
          }

          security_context {
            run_as_non_root            = true
            run_as_user                = var.run_as_user
            run_as_group               = var.run_as_group
            allow_privilege_escalation = false
            read_only_root_filesystem  = true

            capabilities {
              drop = ["ALL"]
            }

            seccomp_profile {
              type = "RuntimeDefault"
            }
          }

          env {
            name  = "NODE_ENV"
            value = "production"
          }

          env {
            name  = "PORT"
            value = tostring(var.port)
          }

          env {
            name  = "PASS23_SITE_KEY"
            value = var.pass23_site_key
          }

          env {
            name  = "PASS23_AUTH_ORIGIN"
            value = var.pass23_auth_origin
          }

          env {
            name  = "PASS23_TRUSTED_GEO_PROVIDER"
            value = var.pass23_trusted_geo_provider
          }

          env {
            name  = "PASS23_PROXY_TYPE"
            value = var.pass23_proxy_type
          }

          env {
            name  = "PASS23_PROXY_MODE"
            value = var.pass23_proxy_mode
          }

          env {
            name  = "PASS23_LOCK_PROXY_MODE"
            value = "true"
          }

          env {
            name  = "PASS23_TRUSTED_PROXY_HOPS"
            value = tostring(var.pass23_trusted_proxy_hops)
          }

          dynamic "env" {
            for_each = var.pass23_default_hostname != null && var.pass23_default_hostname != "" ? [var.pass23_default_hostname] : []
            content {
              name  = "PASS23_DEFAULT_HOSTNAME"
              value = env.value
            }
          }

          env {
            name = "PASS23_SECRET_KEY"
            value_from {
              secret_key_ref {
                name = local.effective_secret_name
                key  = var.secret_key_name
              }
            }
          }

          resources {
            requests = {
              cpu    = var.cpu_request
              memory = var.memory_request
            }
            limits = {
              cpu    = var.cpu_limit
              memory = var.memory_limit
            }
          }

          readiness_probe {
            http_get {
              path   = "/readyz"
              port   = var.port
              scheme = "HTTP"
            }
            initial_delay_seconds = 5
            period_seconds        = 10
            timeout_seconds       = 3
            success_threshold     = 1
            failure_threshold     = 3
          }

          liveness_probe {
            http_get {
              path   = "/healthz"
              port   = var.port
              scheme = "HTTP"
            }
            initial_delay_seconds = 10
            period_seconds        = 15
            timeout_seconds       = 3
            failure_threshold     = 3
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = (local.has_direct_secret ? 1 : 0) + (local.has_existing_secret ? 1 : 0) == 1
      error_message = "Exactly one of pass23_secret_key or existing_secret_name must be provided."
    }
  }
}

resource "kubernetes_service_v1" "this" {
  metadata {
    name      = var.name
    namespace = local.effective_namespace
    labels    = local.common_labels
  }

  spec {
    type     = "ClusterIP"
    selector = local.selector_labels

    port {
      name        = "http"
      port        = var.port
      target_port = var.port
      protocol    = "TCP"
    }
  }
}

resource "kubernetes_pod_disruption_budget_v1" "this" {
  count = local.create_pdb ? 1 : 0

  metadata {
    name      = var.name
    namespace = local.effective_namespace
    labels    = local.common_labels
  }

  spec {
    min_available = var.pdb_min_available

    selector {
      match_labels = local.selector_labels
    }
  }
}

resource "kubernetes_network_policy_v1" "this" {
  count = var.enable_network_policy ? 1 : 0

  metadata {
    name      = var.name
    namespace = local.effective_namespace
    labels    = local.common_labels
  }

  spec {
    pod_selector {
      match_labels = local.selector_labels
    }

    policy_types = ["Ingress", "Egress"]

    ingress {
      dynamic "from" {
        for_each = var.allowed_ingress_sources
        content {
          dynamic "namespace_selector" {
            for_each = length(from.value.namespace_labels) > 0 ? [from.value.namespace_labels] : []
            content {
              match_labels = namespace_selector.value
            }
          }

          dynamic "pod_selector" {
            for_each = length(from.value.pod_labels) > 0 ? [from.value.pod_labels] : []
            content {
              match_labels = pod_selector.value
            }
          }
        }
      }

      ports {
        protocol = "TCP"
        port     = tostring(var.port)
      }
    }

    # Allow cluster DNS resolution
    egress {
      to {
        namespace_selector {}
      }

      ports {
        protocol = "UDP"
        port     = "53"
      }

      ports {
        protocol = "TCP"
        port     = "53"
      }
    }

    # Allow outbound HTTPS (443) for 23Pass policy sync & token verification
    egress {
      dynamic "to" {
        for_each = var.egress_https_cidrs
        content {
          ip_block {
            cidr   = to.value
            except = to.value == "0.0.0.0/0" ? ["169.254.169.254/32"] : null
          }
        }
      }

      ports {
        protocol = "TCP"
        port     = "443"
      }
    }
  }
}
