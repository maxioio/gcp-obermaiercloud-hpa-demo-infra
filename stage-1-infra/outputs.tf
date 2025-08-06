output "gke_cluster_name" {
  value = module.gke_cluster.cluster_name
}

output "gke_location" {
  value = var.gcp_region
}
