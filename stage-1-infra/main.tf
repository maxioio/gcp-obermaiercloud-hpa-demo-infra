provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

module "pubsub_resources" {
  source = "../modules/pubsub"

  gcp_project_id = var.gcp_project_id
  gcp_region     = var.gcp_region
}

module "gke_cluster" {
  source = "../modules/gke"

  gcp_project_id           = var.gcp_project_id
  gcp_region               = var.gcp_region
  pubsub_subscription_name = module.pubsub_resources.subscription_name
  pubsub_worker_sa_email   = module.pubsub_resources.pubsub_worker_sa_email
}
