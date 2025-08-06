# gke/main.tf
# Creates the GKE Autopilot cluster and sets up Workload Identity.

# Google Provider Configuration
provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

provider "kubernetes" {
  host                   = "https://${google_container_cluster.autopilot_cluster.endpoint}"
  cluster_ca_certificate = base64decode(google_container_cluster.autopilot_cluster.master_auth[0].cluster_ca_certificate)
  token                  = data.google_client_config.current.access_token
}

# Data source to retrieve the current OAuth2 token
data "google_client_config" "current" {}

# -----------------------------------------------------------
# GKE Autopilot Cluster
# -----------------------------------------------------------

# Creates a GKE Autopilot cluster
resource "google_container_cluster" "autopilot_cluster" {
  name       = "pubsub-worker-cluster"
  location   = var.gcp_region
  enable_autopilot = true 

  # Configures Workload Identity in the cluster
  workload_identity_config {
    workload_pool = "${var.gcp_project_id}.svc.id.goog"
  }
}

# Creates the Kubernetes Service Account which is linked to the Google IAM SA.
resource "kubernetes_service_account" "pubsub_worker_k8s_sa" {
  metadata {
    name      = "pubsub-worker-sa"
    namespace = "default"
    annotations = {
      # Links the Kubernetes Service Account to the external Google IAM SA
      "iam.gke.io/gcp-service-account" = var.pubsub_worker_sa_email
    }
  }
  depends_on = [
    google_container_cluster.autopilot_cluster
  ]
}

# Allows the IAM Service Account to use Workload Identity.
resource "google_project_iam_member" "pubsub_worker_iam_binding" {
  project = var.gcp_project_id
  role    = "roles/iam.workloadIdentityUser"
  member  = "serviceAccount:${var.gcp_project_id}.svc.id.goog[default/${kubernetes_service_account.pubsub_worker_k8s_sa.metadata[0].name}]"
}