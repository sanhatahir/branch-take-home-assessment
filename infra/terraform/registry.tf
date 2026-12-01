# Adopted configuration: preserve deployed settings during initial import.

resource "google_artifact_registry_repository" "exchange" {
  cleanup_policy_dry_run = true
  deletion_policy        = "DELETE"
  description            = "Container image for Ingestion and Execution API "
  format                 = "DOCKER"
  labels                 = {}
  location               = var.region
  mode                   = "STANDARD_REPOSITORY"
  project                = var.project_id
  repository_id          = "exchange"
  docker_config {
    immutable_tags = false
  }
  vulnerability_scanning_config {
    enablement_config = "INHERITED"
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_artifact_registry_repository_iam_member" "build" {
  location   = var.region
  member     = "serviceAccount:${google_service_account.build.email}"
  project    = var.project_id
  repository = "projects/exchange-rate-demo/locations/us-east4/repositories/exchange"
  role       = "roles/artifactregistry.writer"
  lifecycle {
    prevent_destroy = true
  }
}
