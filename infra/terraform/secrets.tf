# Adopted configuration: preserve deployed settings during initial import.

resource "google_secret_manager_secret" "api" {
  annotations         = {}
  deletion_policy     = "DELETE"
  deletion_protection = false
  labels              = {}
  project             = var.project_id
  secret_id           = "exchange-api-db-password"
  version_aliases     = {}
  replication {
    auto {
    }
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_secret_manager_secret" "ingestion" {
  annotations         = {}
  deletion_policy     = "DELETE"
  deletion_protection = false
  labels              = {}
  project             = var.project_id
  secret_id           = "exchange-ingestion-db-password"
  version_aliases     = {}
  replication {
    auto {
    }
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_secret_manager_secret_iam_member" "api" {
  member    = "serviceAccount:${google_service_account.api.email}"
  project   = var.project_id
  role      = "roles/secretmanager.secretAccessor"
  secret_id = "projects/exchange-rate-demo/secrets/exchange-api-db-password"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_secret_manager_secret_iam_member" "ingestion" {
  member    = "serviceAccount:${google_service_account.ingestion.email}"
  project   = var.project_id
  role      = "roles/secretmanager.secretAccessor"
  secret_id = "projects/exchange-rate-demo/secrets/exchange-ingestion-db-password"
  lifecycle {
    prevent_destroy = true
  }
}
