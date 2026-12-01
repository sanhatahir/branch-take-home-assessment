# Adopted configuration: preserve deployed settings during initial import.

resource "google_storage_bucket" "raw" {
  default_event_based_hold    = false
  deletion_policy             = "DELETE"
  enable_object_retention     = false
  force_destroy               = false
  labels                      = {}
  location                    = "US-EAST4"
  name                        = "exchange-rate-demo-raw"
  project                     = var.project_id
  public_access_prevention    = "enforced"
  requester_pays              = false
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  encryption {
    customer_managed_encryption_enforcement_config {
      restriction_mode = "NotRestricted"
    }
    customer_supplied_encryption_enforcement_config {
      restriction_mode = "FullyRestricted"
    }
    google_managed_encryption_enforcement_config {
      restriction_mode = "NotRestricted"
    }
  }
  hierarchical_namespace {
    enabled = false
  }
  soft_delete_policy {
    retention_duration_seconds = 604800
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_storage_bucket_iam_member" "objectCreator" {
  bucket = "b/exchange-rate-demo-raw"
  member = "serviceAccount:${google_service_account.ingestion.email}"
  role   = "roles/storage.objectCreator"
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_storage_bucket_iam_member" "objectViewer" {
  bucket = "b/exchange-rate-demo-raw"
  member = "serviceAccount:${google_service_account.ingestion.email}"
  role   = "roles/storage.objectViewer"
  lifecycle {
    prevent_destroy = true
  }
}
