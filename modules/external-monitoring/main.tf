# This main.tf creates custom metrics adapter on gke along with related service-accounts and iam bindings.
# Horizontal Pod Autoscaler needs it in order to obtain external metrics, e.g. from Cloud Monitoring 


# Creates a new Namespace named custom-metrics which will be used by the custom metrics adapter deployment.
resource "kubernetes_namespace" "custom_metrics" {
  metadata {
    name = "custom-metrics"
  }
}

# Creates a dedicated Google IAM service account for the Cloud Monitoring
resource "google_service_account" "cm-stackdriver-adapter-sa" {
  account_id   = "cm-stackdriver-adapter"
  display_name = "Service account for Cloud Monitoring"
  project      = var.gcp_project_id
}

# Creates the Kubernetes Service Account which is linked to the Google IAM SA.
resource "kubernetes_service_account" "custom_metrics_sa" {
  metadata {
    name      = "custom-metrics-stackdriver-adapter"
    namespace = "custom-metrics"
    annotations = {
      # Links the Kubernetes Service Account to the external Google IAM SA
      "iam.gke.io/gcp-service-account" = google_service_account.cm-stackdriver-adapter-sa.email
    }
  }
}

resource "google_project_iam_member" "monitoring_viewer_binding" {
  project = var.gcp_project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:${google_service_account.cm-stackdriver-adapter-sa.email}"

  depends_on = [
    google_service_account.cm-stackdriver-adapter-sa
  
  ]
}

resource "google_project_iam_member" "workloadIdentityUser_binding" {
  project = var.gcp_project_id
  role    = "roles/iam.workloadIdentityUser"
  member  = "serviceAccount:${var.gcp_project_id}.svc.id.goog[custom-metrics/custom-metrics-stackdriver-adapter]"

    depends_on = [
    google_service_account.cm-stackdriver-adapter-sa
  
  ]
}


resource "kubernetes_cluster_role_binding" "auth_delegator" {
  metadata {
    name = "custom-metrics:system:auth-delegator"
  }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "system:auth-delegator"
  }
  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.custom_metrics_sa.metadata[0].name
    namespace = kubernetes_service_account.custom_metrics_sa.metadata[0].namespace
  }
}

resource "kubernetes_role_binding" "auth_reader" {
  metadata {
    name      = "custom-metrics-auth-reader"
    namespace = "kube-system"
  }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = "extension-apiserver-authentication-reader"
  }
  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.custom_metrics_sa.metadata[0].name
    namespace = kubernetes_service_account.custom_metrics_sa.metadata[0].namespace
  }
}

resource "kubernetes_cluster_role" "resource_reader" {
  metadata {
    name = "custom-metrics-resource-reader"
  }
  rule {
    api_groups = [""]
    resources  = ["pods", "nodes", "nodes/stats"]
    verbs      = ["get", "list", "watch"]
  }
}

resource "kubernetes_cluster_role_binding" "resource_reader" {
  metadata {
    name = "custom-metrics-resource-reader"
  }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role.resource_reader.metadata[0].name
  }
  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.custom_metrics_sa.metadata[0].name
    namespace = kubernetes_service_account.custom_metrics_sa.metadata[0].namespace
  }
}

resource "kubernetes_deployment" "custom_metrics_adapter" {
  metadata {
    name      = "custom-metrics-stackdriver-adapter"
    namespace = kubernetes_namespace.custom_metrics.metadata[0].name
    labels = {
      run      = "custom-metrics-stackdriver-adapter"
      k8s-app  = "custom-metrics-stackdriver-adapter"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        run     = "custom-metrics-stackdriver-adapter"
        k8s-app = "custom-metrics-stackdriver-adapter"
      }
    }

    template {
      metadata {
        labels = {
          run                              = "custom-metrics-stackdriver-adapter"
          k8s-app                          = "custom-metrics-stackdriver-adapter"
          "kubernetes.io/cluster-service" = "true"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.custom_metrics_sa.metadata[0].name

        container {
          name  = "pod-custom-metrics-stackdriver-adapter"
          image = "gcr.io/gke-release/custom-metrics-stackdriver-adapter:v0.16.2-gke.0"
          image_pull_policy = "Always"

          command = [
            "/adapter",
            "--use-new-resource-model=true",
            "--fallback-for-container-metrics=true"
          ]

          resources {
            limits = {
              cpu    = "250m"
              memory = "200Mi"
            }
            requests = {
              cpu    = "250m"
              memory = "200Mi"
            }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "custom_metrics_adapter" {
  metadata {
    name      = "custom-metrics-stackdriver-adapter"
    namespace = kubernetes_namespace.custom_metrics.metadata[0].name
    labels = {
      run                              = "custom-metrics-stackdriver-adapter"
      k8s-app                          = "custom-metrics-stackdriver-adapter"
      "kubernetes.io/cluster-service" = "true"
      "kubernetes.io/name"            = "Adapter"
    }
  }

  spec {
    selector = {
      run     = "custom-metrics-stackdriver-adapter"
      k8s-app = "custom-metrics-stackdriver-adapter"
    }

    port {
      port        = 443
      protocol    = "TCP"
      target_port = 443
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_api_service" "custom_metrics_v1beta1" {
  metadata {
    name = "v1beta1.custom.metrics.k8s.io"
  }

  spec {
    insecure_skip_tls_verify = true
    group                    = "custom.metrics.k8s.io"
    group_priority_minimum   = 100
    version_priority         = 100
    version                  = "v1beta1"

    service {
      name      = kubernetes_service.custom_metrics_adapter.metadata[0].name
      namespace = kubernetes_service.custom_metrics_adapter.metadata[0].namespace
    }
  }
}

resource "kubernetes_api_service" "custom_metrics_v1beta2" {
  metadata {
    name = "v1beta2.custom.metrics.k8s.io"
  }

  spec {
    insecure_skip_tls_verify = true
    group                    = "custom.metrics.k8s.io"
    group_priority_minimum   = 100
    version_priority         = 200
    version                  = "v1beta2"

    service {
      name      = kubernetes_service.custom_metrics_adapter.metadata[0].name
      namespace = kubernetes_service.custom_metrics_adapter.metadata[0].namespace
    }
  }
}

resource "kubernetes_api_service" "external_metrics_v1beta1" {
  metadata {
    name = "v1beta1.external.metrics.k8s.io"
  }

  spec {
    insecure_skip_tls_verify = true
    group                    = "external.metrics.k8s.io"
    group_priority_minimum   = 100
    version_priority         = 100
    version                  = "v1beta1"

    service {
      name      = kubernetes_service.custom_metrics_adapter.metadata[0].name
      namespace = kubernetes_service.custom_metrics_adapter.metadata[0].namespace
    }
  }
}



