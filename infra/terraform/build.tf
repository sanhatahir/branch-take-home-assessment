# Adopted configuration: preserve deployed settings during initial import.

resource "google_cloudbuild_trigger" "manual" {
  deletion_policy = "DELETE"
  disabled        = false
  ignored_files   = []
  included_files  = []
  location        = "global"
  name            = "exchange-build-manual"
  project         = var.project_id
  service_account = "projects/exchange-rate-demo/serviceAccounts/exchange-build@exchange-rate-demo.iam.gserviceaccount.com"
  substitutions   = {}
  tags            = []
  approval_config {
    approval_required = false
  }
  git_file_source {
    path      = "cloudbuild.yaml"
    repo_type = "GITHUB"
    revision  = "refs/heads/main"
    uri       = "https://github.com/sanhatahir/branch-take-home-assessment"
  }
  source_to_build {
    ref       = "refs/heads/main"
    repo_type = "GITHUB"
    uri       = "https://github.com/sanhatahir/branch-take-home-assessment"
  }
  lifecycle {
    prevent_destroy = true
  }
}
