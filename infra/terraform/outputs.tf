output "api_uri" {
  description = "Existing Cloud Run service URL."
  value       = google_cloud_run_v2_service.api.uri
}

output "database_connection_name" {
  value = google_sql_database_instance.exchange.connection_name
}

output "raw_bucket" {
  value = google_storage_bucket.raw.name
}

output "build_trigger_id" {
  value = google_cloudbuild_trigger.manual.trigger_id
}
