# Adopted configuration: preserve deployed settings during initial import.

resource "google_cloud_scheduler_job" "ingestion" {
  attempt_deadline = "180s"
  deletion_policy  = "DELETE"
  name             = "exchange-ingestion-scheduler-trigger-twice-daily"
  paused           = false
  project          = var.project_id
  region           = var.region
  schedule         = "0 8,20 * * *"
  time_zone        = "Etc/UTC"
  http_target {
    headers     = {}
    http_method = "POST"
    uri         = "https://us-east4-run.googleapis.com/apis/run.googleapis.com/v1/namespaces/exchange-rate-demo/jobs/exchange-ingestion:run"
    oauth_token {
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
      service_account_email = "exchange-scheduler@exchange-rate-demo.iam.gserviceaccount.com"
    }
  }
  retry_config {
    max_backoff_duration = "3600s"
    max_doublings        = 5
    max_retry_duration   = "0s"
    min_backoff_duration = "5s"
    retry_count          = 0
  }
  lifecycle {
    prevent_destroy = true
  }
}
