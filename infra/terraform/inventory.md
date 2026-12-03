# Observed adoption inventory

This page records how the Google Cloud project was set up when Terraform took
over managing it. Use it to understand what was already there at the time.

Read-only inventory from `exchange-rate-demo`, November 30, 2026. Metadata only;
no secret payloads or SQL data were requested. Replan before changes because
configuration may have changed since this snapshot.

| Area | Preserved observed settings |
| --- | --- |
| SQL | `exchange-db`, PostgreSQL 16 Enterprise, **db-g1-small**, single zone us-east4-c |
| SQL storage | 10 GB SSD, auto-resize on, limit 0 (unlimited) |
| SQL protection | Deletion protection, backups and PITR enabled; seven backups and seven log-retention days |
| SQL networking | Public IPv4, no authorized networks, encrypted-only, Google-managed CAS CA |
| SQL flags | `cloudsql.iam_authentication=on`; the applications still use built-in database users |
| Database | `exchange`, UTF8, en_US.UTF8 |
| API | `exchange-api`, public with IAM invoker check disabled, all ingress |
| API scaling | Service-level minimum **1**, maximum **1**, concurrency 5, timeout 30 seconds |
| API runtime | 1 CPU, 512 MiB, request-based CPU allocation, startup boost and default TCP probe |
| API secret | `exchange-api-db-password`, **latest** |
| Ingestion | One task, default parallelism, 1 CPU, 512 MiB, 900 seconds, one retry |
| Command | `python -m exchange_rates.ingestion.cli daily` |
| Ingestion secret | `exchange-ingestion-db-password`, version **1** |
| Both image digests | `sha256:60d768dfad2333eb774e6e134058898c05fefd3fbeb9f4c3317dd0f32613fa36` |
| Raw bucket | `exchange-rate-demo-raw`, regional us-east4 Standard, uniform access, public access prevented, seven-day soft delete |
| Registry | `exchange` in us-east4, existing description and scanning settings |
| Build trigger | `exchange-build-manual`, **global**, manual GitHub source at main, `cloudbuild.yaml` |
| Scheduler | `exchange-ingestion-scheduler-trigger-twice-daily`, us-east4, `0 8,20 * * *`, Etc/UTC, OAuth |
| Scheduler target | Existing regional Run v1 execution URL, not rewritten to v2 |

## Existing access grants adopted

- API and ingestion: project Cloud SQL Client.
- Build: project Logs Writer and repository Artifact Registry Writer.
- Ingestion: raw-bucket Object Creator and Object Viewer.
- Each runtime: Secret Accessor on its own password secret.
- Existing personal API Invoker membership.

IAM uses individual memberships and preserves unrelated existing grants.

## Findings left unchanged

The captured ingestion-job IAM policy has no bindings; project IAM also has no
Invoker grant for `exchange-scheduler`. The schedule references that account.
Successful manual execution does not establish that the scheduled identity can
invoke the job. Review inherited permissions and a scheduled execution separately;
add job-scoped Invoker only as a separately reviewed change if needed. This
configuration does not invent that absent grant.

Artifact Registry reports vulnerability scanning disabled because the Container
Scanning API is not enabled. It is not enabled by adoption. The default Compute
service account has an Editor grant; that unrelated grant is left unmanaged.
Public API access, the latest secret alias, and unlimited disk auto-resize are
preserved, not silently hardened or resized.

## Out of scope

- Project creation, billing linkage, budgets and budget alerts.
- PostgreSQL users, passwords, SQL schemas, grants and data; migrations remain
  managed through `database/` and the application, independently of Terraform.
- Secret versions and payloads; service-account keys.
- Google-managed agents and grants; owner/Editor policies.
- GitHub App installation/account authorization. No second-generation build
  connections were found in us-east4 or global, so none are defined.
- Raw objects, container images, executions, logs, historical monitoring data.
- Terraform provisioning of the state bucket (created separately by the owner).

The owner subsequently created `exchange-rate-demo-tfstate` manually. Its GCS
backend is configured and initialized. The owner subsequently confirmed applying
the 33-resource import-only plan and obtaining a final no-change plan. The state
bucket's verified lifecycle now retains noncurrent versions for 30 days.
See the README for state-bucket lifecycle/access settings.

Only ten already-enabled application APIs are adopted. Other automatically
enabled APIs are left unmanaged.
