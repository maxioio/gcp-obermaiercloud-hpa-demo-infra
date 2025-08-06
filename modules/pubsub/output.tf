# pubsub/output.tf
# Exports important information from the module that can be used by other modules.

# Exports the name of the topic
output "topic_name" {
  description = "The name of the created Pub/Sub topic."
  value       = google_pubsub_topic.fibonacci_topic.name
}

# Exports the name of the subscription
output "subscription_name" {
  description = "The name of the created Pub/Sub subscription."
  value       = google_pubsub_subscription.fibonacci_sub.name
}

# Exports the email address of the Pub/Sub worker service account
output "pubsub_worker_sa_email" {
  description = "The email address of the Pub/Sub worker service account."
  value       = google_service_account.pubsub_worker_sa.email
}