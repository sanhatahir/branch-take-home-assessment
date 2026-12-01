# Adopted configuration: preserve deployed settings during initial import.

resource "google_project_iam_member" "api_cloudsql_client" {
  member  = "serviceAccount:${google_service_account.api.email}"
  project = var.project_id
  role    = "roles/cloudsql.client"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "build_logging_logWriter" {
  member  = "serviceAccount:${google_service_account.build.email}"
  project = var.project_id
  role    = "roles/logging.logWriter"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "ingestion_cloudsql_client" {
  member  = "serviceAccount:${google_service_account.ingestion.email}"
  project = var.project_id
  role    = "roles/cloudsql.client"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "api" {
  account_id      = "exchange-api"
  deletion_policy = "DELETE"
  disabled        = false
  display_name    = "exchange-api"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "build" {
  account_id      = "exchange-build"
  deletion_policy = "DELETE"
  disabled        = false
  display_name    = "exchange-build"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "ingestion" {
  account_id      = "exchange-ingestion"
  deletion_policy = "DELETE"
  disabled        = false
  display_name    = "exchange-ingestion"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "scheduler" {
  account_id      = "exchange-scheduler"
  deletion_policy = "DELETE"
  disabled        = false
  display_name    = "exchange-scheduler"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}
