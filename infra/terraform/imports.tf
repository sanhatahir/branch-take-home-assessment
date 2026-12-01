# Existing-resource adoption only. Plan before importing; do not apply unreviewed changes.

import {
  to = google_service_account.api
  id = "projects/exchange-rate-demo/serviceAccounts/exchange-api@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_service_account.ingestion
  id = "projects/exchange-rate-demo/serviceAccounts/exchange-ingestion@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_service_account.scheduler
  id = "projects/exchange-rate-demo/serviceAccounts/exchange-scheduler@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_service_account.build
  id = "projects/exchange-rate-demo/serviceAccounts/exchange-build@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_storage_bucket.raw
  id = "exchange-rate-demo-raw"
}

import {
  to = google_artifact_registry_repository.exchange
  id = "projects/exchange-rate-demo/locations/us-east4/repositories/exchange"
}

import {
  to = google_sql_database_instance.exchange
  id = "projects/exchange-rate-demo/instances/exchange-db"
}

import {
  to = google_sql_database.exchange
  id = "projects/exchange-rate-demo/instances/exchange-db/databases/exchange"
}

import {
  to = google_secret_manager_secret.api
  id = "projects/exchange-rate-demo/secrets/exchange-api-db-password"
}

import {
  to = google_secret_manager_secret_iam_member.api
  id = "projects/exchange-rate-demo/secrets/exchange-api-db-password roles/secretmanager.secretAccessor serviceAccount:exchange-api@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_secret_manager_secret.ingestion
  id = "projects/exchange-rate-demo/secrets/exchange-ingestion-db-password"
}

import {
  to = google_secret_manager_secret_iam_member.ingestion
  id = "projects/exchange-rate-demo/secrets/exchange-ingestion-db-password roles/secretmanager.secretAccessor serviceAccount:exchange-ingestion@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_cloud_run_v2_service.api
  id = "projects/exchange-rate-demo/locations/us-east4/services/exchange-api"
}

import {
  to = google_cloud_run_v2_job.ingestion
  id = "projects/exchange-rate-demo/locations/us-east4/jobs/exchange-ingestion"
}

import {
  to = google_cloud_scheduler_job.ingestion
  id = "projects/exchange-rate-demo/locations/us-east4/jobs/exchange-ingestion-scheduler-trigger-twice-daily"
}

import {
  to = google_cloudbuild_trigger.manual
  id = "projects/exchange-rate-demo/locations/global/triggers/5016a95a-8cc3-4628-a9e2-3d76edd8f0e9"
}

import {
  to = google_project_iam_member.api_cloudsql_client
  id = "exchange-rate-demo roles/cloudsql.client serviceAccount:exchange-api@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_project_iam_member.ingestion_cloudsql_client
  id = "exchange-rate-demo roles/cloudsql.client serviceAccount:exchange-ingestion@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_project_iam_member.build_logging_logWriter
  id = "exchange-rate-demo roles/logging.logWriter serviceAccount:exchange-build@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_storage_bucket_iam_member.objectCreator
  id = "b/exchange-rate-demo-raw roles/storage.objectCreator serviceAccount:exchange-ingestion@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_storage_bucket_iam_member.objectViewer
  id = "b/exchange-rate-demo-raw roles/storage.objectViewer serviceAccount:exchange-ingestion@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_artifact_registry_repository_iam_member.build
  id = "projects/exchange-rate-demo/locations/us-east4/repositories/exchange roles/artifactregistry.writer serviceAccount:exchange-build@exchange-rate-demo.iam.gserviceaccount.com"
}

import {
  to = google_cloud_run_v2_service_iam_member.api_invoker
  id = "projects/exchange-rate-demo/locations/us-east4/services/exchange-api roles/run.invoker user:st.forlearning@gmail.com"
}

import {
  to = google_project_service.artifactregistry
  id = "exchange-rate-demo/artifactregistry.googleapis.com"
}

import {
  to = google_project_service.cloudbuild
  id = "exchange-rate-demo/cloudbuild.googleapis.com"
}

import {
  to = google_project_service.cloudscheduler
  id = "exchange-rate-demo/cloudscheduler.googleapis.com"
}

import {
  to = google_project_service.iam
  id = "exchange-rate-demo/iam.googleapis.com"
}

import {
  to = google_project_service.logging
  id = "exchange-rate-demo/logging.googleapis.com"
}

import {
  to = google_project_service.monitoring
  id = "exchange-rate-demo/monitoring.googleapis.com"
}

import {
  to = google_project_service.run
  id = "exchange-rate-demo/run.googleapis.com"
}

import {
  to = google_project_service.secretmanager
  id = "exchange-rate-demo/secretmanager.googleapis.com"
}

import {
  to = google_project_service.sqladmin
  id = "exchange-rate-demo/sqladmin.googleapis.com"
}

import {
  to = google_project_service.storage
  id = "exchange-rate-demo/storage.googleapis.com"
}
