output "cluster_name" {
  description = "The name of the created GKE Autopilot cluster."
  value       = google_container_cluster.autopilot_cluster.name
}