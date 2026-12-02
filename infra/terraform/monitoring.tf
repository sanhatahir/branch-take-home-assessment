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

resource "google_monitoring_alert_policy" "scheduler_success" {
  count = var.scheduler_failure_email == null ? 0 : 1

  project               = var.project_id
  display_name          = "Scheduled exchange ingestion completed successfully"
  combiner              = "OR"
  notification_channels = [google_monitoring_notification_channel.scheduler_failure[0].name]

  conditions {
    display_name = "Scheduler-triggered Cloud Run execution succeeded"
    condition_matched_log {
      filter = <<-EOT
        resource.type="cloud_run_job"
        resource.labels.project_id="${var.project_id}"
        resource.labels.location="${google_cloud_run_v2_job.ingestion.location}"
        resource.labels.job_name="${google_cloud_run_v2_job.ingestion.name}"
        log_id("cloudaudit.googleapis.com/system_event")
        protoPayload.methodName="/Jobs.RunJob"
        protoPayload.response.metadata.annotations."run.googleapis.com/creator"="${google_service_account.scheduler.email}"
        protoPayload.response.status.conditions.type="Completed"
        protoPayload.response.status.succeededCount>0
        severity=INFO
      EOT
    }
  }

  alert_strategy {
    auto_close = "1800s"
    notification_rate_limit {
      period = "300s"
    }
  }

  documentation {
    mime_type = "text/markdown"
    content   = "Cloud Run confirmed that the exchange ingestion execution started by Cloud Scheduler completed successfully. Open the matching log entry for execution details."
  }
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
