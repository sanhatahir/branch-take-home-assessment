resource "google_project_service" "iamcredentials" {
  project            = var.project_id
  service            = "iamcredentials.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "sts" {
  project            = var.project_id
  service            = "sts.googleapis.com"
  disable_on_destroy = false
}

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project_id
  workload_identity_pool_id = "github-actions"
  display_name              = "GitHub Actions"

  depends_on = [google_project_service.iam]
}

resource "google_iam_workload_identity_pool_provider" "exchange_api" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "exchange-api"
  display_name                       = "Exchange API deployment"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }
  attribute_condition = <<-CEL
    assertion.repository_owner_id == '113550291' &&
    assertion.repository_id == '1444827684' &&
    assertion.ref == 'refs/heads/main' &&
    assertion.event_name == 'push' &&
    assertion.workflow_ref == 'sanhatahir/branch-take-home-assessment/.github/workflows/tests.yml@refs/heads/main'
  CEL
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }

  depends_on = [google_project_service.sts]
}

resource "google_service_account" "api_deploy" {
  project      = var.project_id
  account_id   = "exchange-api-deploy"
  display_name = "Exchange API deployment"
}

resource "google_service_account_iam_member" "github_deploy" {
  service_account_id = google_service_account.api_deploy.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_id/1444827684"

  depends_on = [
    google_iam_workload_identity_pool_provider.exchange_api,
    google_project_service.iamcredentials,
  ]
}

resource "google_artifact_registry_repository_iam_member" "api_deploy" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.exchange.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.api_deploy.email}"
}

resource "google_cloud_run_v2_service_iam_member" "api_deploy" {
  project  = var.project_id
  location = google_cloud_run_v2_service.api.location
  name     = google_cloud_run_v2_service.api.name
  role     = "roles/run.developer"
  member   = "serviceAccount:${google_service_account.api_deploy.email}"
}

resource "google_service_account_iam_member" "api_runtime_use" {
  service_account_id = google_service_account.api.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.api_deploy.email}"
}
