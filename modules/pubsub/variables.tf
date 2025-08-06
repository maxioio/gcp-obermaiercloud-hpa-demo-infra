variable "gcp_project_id" {
  description = "The ID of the GCP project where the Pub/Sub resources will be created."
  type        = string
}

variable "gcp_region" {
  description = "The region where the Pub/Sub resources will be created. Used for unique resource names if necessary."
  type        = string
}