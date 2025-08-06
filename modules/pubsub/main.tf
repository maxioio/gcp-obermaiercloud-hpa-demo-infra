# pubsub/main.tf
# Creates the Pub/Sub topic, subscription, and the necessary IAM role binding.

# Creates a Pub/Sub topic
resource "google_pubsub_topic" "fibonacci_topic" {
  name    = "fibonacci-requests"
  project = var.gcp_project_id
}

# Creates a Pub/Sub subscription for the topic
resource "google_pubsub_subscription" "fibonacci_sub" {
  name    = "fibonacci-processor-sub"
  project = var.gcp_project_id
  topic   = google_pubsub_topic.fibonacci_topic.name

  # Configures message delivery, if desired.
  ack_deadline_seconds = 60
}

# Creates a dedicated Google IAM service account for the Pub/Sub worker
resource "google_service_account" "pubsub_worker_sa" {
  account_id   = "pubsub-worker-sa"
  display_name = "Service account for Pub/Sub worker pods"
  project      = var.gcp_project_id
}

# Grants the 'pubsub.subscriber' role to the service account
# This allows the worker to pull messages from the subscription.
resource "google_project_iam_member" "pubsub_subscriber_binding" {
  project = var.gcp_project_id
  role    = "roles/pubsub.subscriber"
  member  = "serviceAccount:${google_service_account.pubsub_worker_sa.email}"
}