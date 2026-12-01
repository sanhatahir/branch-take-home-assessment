# Adopted configuration: preserve deployed settings during initial import.

resource "google_project_service" "artifactregistry" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "artifactregistry.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "cloudbuild" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "cloudbuild.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "cloudscheduler" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "cloudscheduler.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "iam" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "iam.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "logging" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "logging.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "monitoring" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "monitoring.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "run" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "run.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "secretmanager" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "secretmanager.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "sqladmin" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "sqladmin.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "storage" {
  deletion_policy    = "DELETE"
  project            = var.project_id
  disable_on_destroy = false
  service            = "storage.googleapis.com"
  lifecycle {
    prevent_destroy = true
  }
}
