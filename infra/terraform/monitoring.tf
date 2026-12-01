resource "google_monitoring_notification_channel" "scheduler_failure" {
  count = var.scheduler_failure_email == null ? 0 : 1

  project      = var.project_id
  display_name = "Scheduled ingestion failure email"
  type         = "email"
  labels = {
    email_address = var.scheduler_failure_email
  }

  depends_on = [google_project_service.monitoring]
}

resource "google_monitoring_alert_policy" "scheduler_failure" {
  count = var.scheduler_failure_email == null ? 0 : 1

  project               = var.project_id
  display_name          = "Exchange ingestion scheduler attempt failed"
  combiner              = "OR"
  notification_channels = [google_monitoring_notification_channel.scheduler_failure[0].name]

  conditions {
    display_name = "Scheduler logged a failed attempt"
    condition_matched_log {
      filter = <<-EOT
        resource.type="cloud_scheduler_job"
        resource.labels.project_id="${var.project_id}"
        resource.labels.location="${google_cloud_scheduler_job.ingestion.region}"
        resource.labels.job_id="${google_cloud_scheduler_job.ingestion.name}"
        log_id("cloudscheduler.googleapis.com/executions")
        jsonPayload."@type"="type.googleapis.com/google.cloud.scheduler.logging.AttemptFinished"
        severity>=ERROR
      EOT
    }
  }

  alert_strategy {
    auto_close = "86400s"
    notification_rate_limit {
      period = "300s"
    }
  }

  documentation {
    mime_type = "text/markdown"
    content   = "Cloud Scheduler logged a failed attempt to start exchange ingestion. Open the matching entry in Logs Explorer and check the HTTP status and debugInfo."
  }
}
