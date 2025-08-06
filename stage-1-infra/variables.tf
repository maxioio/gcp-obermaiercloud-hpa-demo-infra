# variables.tf
# Defines the input variables for the root Terraform configuration.

variable "gcp_project_id" {
  description = "The ID of your GCP project."
  type        = string
}

variable "gcp_region" {
  description = "The region where the resources will be deployed."
  type        = string
  default     = "europe-west1"
}
