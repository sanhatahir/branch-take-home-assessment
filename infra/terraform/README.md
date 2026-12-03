# Adoption of existing infrastructure

This configuration represents project **exchange-rate-demo** as observed on
November 30, 2026. It is not a fresh-environment template. Preparation proposed no
resource creates, updates, or deletes. The owner subsequently confirmed applying
the import-only plan and obtaining a final **No changes** plan. The 33 existing
resources are now tracked in the GCS backend.

The reviewed initial import plan showed:

```text
Plan: 33 to import, 0 to add, 0 to change, 0 to destroy.
```

After adoption, expect **No changes** unless configuration or deployed resources
have changed. See [the inventory](inventory.md) for preserved settings and exclusions.

## Configuration

| File | Existing resources |
| --- | --- |
| `services.tf` | Ten enabled application APIs |
| `iam.tf` | Four dedicated service accounts and three project memberships |
| `storage.tf` | Raw bucket and two ingestion access grants |
| `database.tf` | SQL instance and application database |
| `secrets.tf` | Two secret containers and their reader grants; no payloads |
| `registry.tf` | Repository and build-account writer membership |
| `build.tf` | Global manual build trigger |
| `run.tf` | Public API service with the Invoker IAM check disabled, ingestion job, and existing personal API Invoker grant |
| `scheduler.tf` | Existing twice-daily schedule |
| `imports.tf` | Existing-resource import IDs |

Provider versions/checksums are pinned in `.terraform.lock.hcl`; commit that
file. Project and region variables validate the existing adoption target. Image
defaults independently match the deployed API and job digests. Change none of
these values during adoption.

When updating provider versions, generate checksums for both local Windows and
GitHub Actions Linux before committing the lock file:

```powershell
terraform '-chdir=infra/terraform' providers lock '-platform=windows_amd64' '-platform=linux_amd64'
```

CI initializes with `-lockfile=readonly`; it must already have the Linux content
checksum so subsequent validation can verify the extracted provider package.

`prevent_destroy` guards protect resource declarations. Removing a declaration
also removes its lifecycle guard, so continue reviewing every plan. Enabled APIs
use `disable_on_destroy = false`. IAM resources adopt individual memberships,
not authoritative policies that could remove other principals.

## Read-only review

Use Terraform 1.14 or newer within 1.x. Run from the repository root in PowerShell:

```powershell
terraform '-chdir=infra/terraform' fmt -check

$env:GOOGLE_OAUTH_ACCESS_TOKEN = (gcloud.cmd auth print-access-token).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Google sign-in is required.' }
try {
    terraform '-chdir=infra/terraform' init -input=false -lockfile=readonly
    if ($LASTEXITCODE -ne 0) { throw 'Backend initialization failed.' }
    terraform '-chdir=infra/terraform' validate
    terraform '-chdir=infra/terraform' plan -input=false '-out=adoption.tfplan'
    if ($LASTEXITCODE -ne 0) { throw 'Plan failed; do not proceed.' }
    terraform '-chdir=infra/terraform' show -json adoption.tfplan |
        Out-File -FilePath infra/terraform/adoption.tfplan.json -Encoding utf8
    python scripts/check_terraform_adoption.py infra/terraform/adoption.tfplan.json
} finally {
    Remove-Item Env:GOOGLE_OAUTH_ACCESS_TOKEN -ErrorAction SilentlyContinue
}
```

The token is ephemeral and not printed or written into configuration. No
service-account key is needed. The Google account must have permission to read
each resource. Application Default Credentials are an alternative when separately
configured; never commit credentials.

The adoption guard rejects creates, updates, replacements, deletions, and
incomplete plans. It also accepts a no-change plan after imports are recorded.
Use normal, explicitly reviewed plan/apply workflows for future intentional
infrastructure changes; the guard deliberately rejects those changes.
Plan files and JSON can contain private configuration metadata and
are ignored by Git, along with local state and provider binaries.

## Backend and imports are separate steps

The owner created `exchange-rate-demo-tfstate` separately in the Console.
`backend.tf` now uses this existing bucket with prefix
`exchange-rate-demo/adoption`. Initialization succeeded, and a new import-only
plan was generated against GCS. Terraform did not create or adopt the bucket.
The raw-data bucket is not reused for state. The state bucket has uniform access,
enforced public access prevention, and object versioning enabled.

The owner adjusted the lifecycle rules; a subsequent read-only check verified
that only one rule remains, deleting noncurrent versions after **30 days**.
The previous newer-version-count deletion rule was removed.
Existing project-owner/editor/viewer legacy
grants are also unchanged, so this is not an audit of least-privilege state access.

Initialization/planning can create empty state and temporary lock metadata;
neither operation alone records application imports. The owner has now recorded
the imports by applying the reviewed plan. `backend.gcs.tf.example` is inert reference only.

Always regenerate and review a plan against the selected backend. Do not reuse
the earlier local-backend plan. The import-only apply was completed separately
by the owner, who confirmed the following plan showed no changes.
Import blocks may remain as an
auditable, idempotent mapping. Do not run destroy or force replacement commands.

Avoid simultaneous Console edits; if the deployment changes, refresh the plan.
State files remain in GCS; no state or plan artifacts belong in Git.

## One narrow provider compatibility exception

The SQL API reports its unset maintenance schedule as day zero. The provider
rejects configuring day zero, but omitting the block proposes clearing it.
`database.tf` therefore ignores **only** `settings[0].maintenance_window` during
adoption. There is no blanket ignore rule. A future explicit schedule change
must remove that exception after review. Automatic maintenance versions are not
pinned; other database settings remain visible to the plan.

## Validation

The Terraform CI workflow formats, initializes provider plugins, and validates
without Google credentials. It never runs a live plan or apply. Adoption does
not fix missing permissions, change public access, or rotate/pin secret versions.

References: [import blocks](https://developer.hashicorp.com/terraform/language/import),
[generated import configuration](https://developer.hashicorp.com/terraform/language/import/generating-configuration),
[Cloud Run resource](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/cloud_run_v2_service).
