# Google Cloud deployment

Follow this guide to put the exchange-rate API online and keep its data up to
date. It covers setting up the database, publishing the API, and checking that
visitors can get a rate.

Project: `exchange-rate-demo`. Region: `us-east4`. One user, negligible traffic,
approximately $110/month budget target. See [automatic API releases](#automatic-api-releases)
for the routine API release path.

The Part 1 DuckDB scripts remain independently usable. This implementation uses
the same country and Frankfurter sources but validates a complete snapshot before
publishing it to PostgreSQL. The demo uses Cloud Run minimum instances **0**,
accepting cold starts to reduce idle costs, instead of the proposal's minimum 1.



The manual steps below document the original cloud setup.
Review the Console's estimate before creating paid resources. The $110 target is
not a verified bill or hard cap; Cloud SQL is the main always-on expense. Keep
the existing project budget alerts. No fixed price is promised here.

### 1. Database

In project `exchange-rate-demo`, create a **PostgreSQL 16, Enterprise** Cloud SQL
instance in `us-east4`, with single-zone availability and the smallest suitable
demo machine shown in the Console. Avoid Enterprise Plus, regional HA, replicas,
or optional add-ons for this demo. Review disk/backup settings and estimate;
enable automated backups and deletion protection. Keep public IP for the Cloud
SQL connector, with **no authorized external networks**. Cloud Run will use the
built-in Cloud SQL connection and Unix socket, not a direct exposed connection.
This avoids requiring a VPC connector for the demo.

Create database `exchange` and separate built-in users `exchange_api` and
`exchange_ingestion` with independently generated passwords. As `postgres`, open
Cloud SQL Studio on database `exchange`. Run the contents of `database/migrations/001_initial.sql` inside
one `BEGIN; ... COMMIT;` script, followed by `database/permissions.sql` inside another
transaction. The Python migrator is the equivalent CLI alternative when needed;
do not run schema initialization at API startup or as the ingestion user.

The permission script grants the API only reporting-view reads and ingestion
only core-table data access. It removes the elevated `cloudsqlsuperuser` role
from the two app logins when that Cloud SQL role exists, and removes their
`CREATEDB` and `CREATEROLE` attributes. Do not use the owner
credentials in either runtime. The application owner must own the views so they
can expose reporting data while the API has no core-schema privileges.

### 2. Bucket and secrets

Create a uniquely named, regional Standard bucket in `us-east4`, with uniform
bucket-level access and public access prevention. Avoid retention policies that
lock you into storage charges. Don't expire raw bundles if you want to rebuild
all historical data from GCS. Review soft-delete retention costs in the Console.

Create two Secret Manager secrets for the database passwords. Grant each runtime
service account Secret Manager Secret Accessor on **its own secret** only.
Grant `exchange-ingestion` Storage Object Creator and Storage Object Viewer on
the raw bucket. Neither the API account nor Scheduler needs bucket access.
Grant the API and ingestion accounts Cloud SQL Client on the project.

### 3. Build the image

Create an Artifact Registry **Docker** repository named `exchange` in `us-east4`.
After the code has been reviewed and pushed by the owner, connect the repository
through Cloud Build's Console and create a **manual** trigger using
`cloudbuild.yaml`. Use a dedicated build service account with Artifact Registry
Writer scoped to this repository and Logs Writer for build logs; configure source
access as prompted by the connection wizard. Run the trigger manually. Copy the
resulting image's **digest** from Artifact Registry and use the same digest for
the API and ingestion job. This build configuration never deploys anything.

### 4. Ingestion job and first backfill

Create a Cloud Run **job** from the image, in `us-east4`:

| Setting | Value |
| --- | --- |
| Service account | `exchange-ingestion` |
| Command | `python` |
| Initial arguments, separate entries | `-m`, `exchange_rates.ingestion.cli`, `backfill`, `--start`, `2026-01-01` |
| Tasks / parallelism | 1 / 1 |
| CPU / memory | 1 CPU / 512 MiB initially |
| Task timeout / retries | 15 minutes / 1 retry |
| Cloud SQL connection | Attach the instance created above |
| `PGHOST` | `/cloudsql/PROJECT:REGION:INSTANCE` using the instance connection name |
| `PGDATABASE`, `PGUSER` | `exchange`, `exchange_ingestion` |
| `PGPASSWORD` | Reference the ingestion password secret, pinned version |
| `RAW_BUCKET` | Your bucket name |

Execute once. Inspect logs and verify data in Studio before proceeding. Change
the stored arguments to `-m`, `exchange_rates.ingestion.cli`, `daily` after the backfill.
The job's PostgreSQL user cannot create tables: initialize the database first.

### 5. Public API service

Create a Cloud Run **service** from the same image digest in `us-east4`:

| Setting | Value |
| --- | --- |
| Name | `exchange-api` |
| Service account | `exchange-api` |
| Authentication | Allow public access (Invoker IAM check disabled) |
| Ingress | All |
| Billing | Request based |
| Minimum / maximum instances | 0 / 1 (service-level maximum where offered) |
| CPU / memory | 1 CPU / 512 MiB initially |
| Container port | 8080 |
| Request timeout / concurrency | 30 seconds / 5 |
| Cloud SQL connection | The same instance |
| `PGHOST`, `PGDATABASE` | Same as the job |
| `PGUSER` | `exchange_api` |
| `PGPASSWORD` | API password secret, pinned version |

Leave the image's default command in place. Use a TCP startup probe on port 8080;
do not configure an HTTP probe that inadvertently exposes sensitive data.
All [API endpoints](api.md) are intentionally public over HTTPS, including health,
readiness, and interactive documentation. Callers need no identity token or
Invoker role. The service uses its own runtime identity and read-only database
login. Cloud IAM and database permissions still govern access to secrets,
PostgreSQL, ingestion, and deployment.

### 6. Schedule and observe

Only after the manual backfill and API checks pass, create a schedule for the
ingestion job using Cloud Run's scheduling integration / Cloud Scheduler. Use
`0 8,20 * * *`, timezone `America/New_York`, for 8 a.m. and 8 p.m. Eastern time.
Use `exchange-scheduler` as the trigger identity,
grant it Cloud Run Invoker **on the job**, and use OAuth for the Google Run API's
job execution endpoint. If creating the Scheduler HTTP target manually, it is:

```text
POST https://run.googleapis.com/v2/projects/exchange-rate-demo/locations/us-east4/jobs/JOB_NAME:run
Body: {}
OAuth scope: https://www.googleapis.com/auth/cloud-platform
```

The scheduler uses OAuth to start the ingestion job. Public API requests do not
require a token.
Successful submission means the job execution was accepted, not that ingestion
finished. Inspect Cloud Run execution status and logs separately. Create a failed
execution alert for the job and API 5xx alerts in Monitoring; validate the email
notification channel. Use `/readyz` and `mart.freshness` to inspect publication
freshness, accounting for weekends/holidays. Alert creation is manual and isn't
implemented by this repository.

### 7. Smoke checks and rollback

Verify the public endpoints from PowerShell without credentials.

```powershell
$apiUrl = 'YOUR_CLOUD_RUN_HTTPS_URL'
Invoke-RestMethod -Uri "$apiUrl/health"
Invoke-RestMethod -Uri "$apiUrl/healthz"
Invoke-RestMethod -Uri "$apiUrl/readyz"
Invoke-RestMethod -Uri "$apiUrl/openapi.json"
Invoke-RestMethod -Uri "$apiUrl/v1/exchange-rate?source_country=PER&target_country=AUS"
```

Open `/docs` and `/redoc` in a browser and confirm they load without sign-in.
Confirm the rate request returns a rate and effective date. Check USD,
same-currency, unknown-country, ambiguous-currency, malformed-date, and
historical weekend cases. Confirm that
two executions don't duplicate rows and that new raw objects appear in GCS.

To roll back code, route API traffic to the previous working revision and set the
job back to its prior image digest. Failed ingestion transactions already roll
back automatically. Code rollback doesn't reverse a database migration: future
schema migrations must preserve compatibility or have a separate recovery plan.

Official references: [Cloud Run public access](https://docs.cloud.google.com/run/docs/authenticating/public),
[Cloud SQL connections](https://docs.cloud.google.com/sql/docs/postgres/connect-run),
[Cloud SQL Studio](https://docs.cloud.google.com/sql/docs/postgres/manage-data-using-studio),
[Cloud Run container configuration](https://docs.cloud.google.com/run/docs/configuring/services/containers),
[job schedules](https://docs.cloud.google.com/run/docs/execute/jobs-on-schedule), and
[minimum instances](https://docs.cloud.google.com/run/docs/configuring/min-instances).

## Automatic API releases

A push to `main` runs the tests, dependency audit, Bandit, and container build
in [GitHub Actions](../.github/workflows/tests.yml). After verification, the
release job publishes the image to Artifact Registry and deploys its digest to
the existing Cloud Run API. Deployments run one at a time. If `main` advances
before rollout, the job skips the superseded commit.

Apply the reviewed Terraform deployment-identity changes once to enable this
workflow. GitHub authenticates through Workload Identity Federation using a
dedicated deployment account. The identity provider accepts pushes to `main`
from this repository using the GitHub Actions `production` environment. No service account key is needed.

Terraform manages the service configuration and ignores the API image field
after creation. The ingestion job retains its independent image pin. The
manual Cloud Build trigger remains available for manual releases.
