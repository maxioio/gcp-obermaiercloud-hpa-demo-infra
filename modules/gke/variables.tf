# gke/variables.tf
# Defines the input variables expected from the parent module.

variable "gcp_project_id" {
  description = "The ID of the GCP project where the GKE cluster will be created."
  type        = string
}

variable "gcp_region" {
  description = "The region where the GKE cluster will be created."
  type        = string
}

variable "pubsub_subscription_name" {
  description = "The name of the Pub/Sub Subscription used for the HPA metric target."
  type        = string
}

variable "pubsub_worker_sa_email" {
  description = "The email address of the Pub/Sub Worker Service Account used for Workload Identity."
  type        = string
}
