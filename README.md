# Country Exchange Rates

**Author**: Sanha Tahir\
**Contact**: [sanha.tahir@gmail.com](mailto:sanha.tahir@gmail.com)

Hi!

Thank you for taking the time to look through this project - hope you learn something new or useful!

This project came about as part of an application, but pretty soon morphed into a whole thing. The main thing this pipeline answers (end-to-end) is: "On day X, what was the exchange rate between the currencies of two countries?" 

On the whole, the  project includes a FastAPI service, a replayable PostgreSQL
ingestion pipeline.

## Try the API in Swagger UI

Open the [hosted Swagger Docs](https://exchange-api-3xzm7xgfmq-uk.a.run.app/docs)
to try the public demo. Expand `GET /v1/exchange-rate`, select **Try it out**,
enter `PER` and `AUS` as the source and target countries, and select **Execute**.

For a local run:

1. From the repository root, start the API and PostgreSQL with Docker Compose.

   ```powershell
   docker compose up --build -d
   ```

2. Load exchange-rate data using the snapshot and replay steps in the
   [local development guide](docs/local-development.md).
3. Open [Swagger Docs](http://127.0.0.1:8080/docs), expand
   `GET /v1/exchange-rate`, and select **Try it out**. Enter `PER` for
   `source_country` and `AUS` for `target_country`, then select **Execute**.

The response includes the currency pair, the rate in target currency per unit of
source currency, and the effective publication date. Leave `requested_date` blank
to use the latest available common publication date. See the
[API contract](docs/api.md) for currency selection, response fields, and errors.

### Health and readiness

- [`GET /health`](https://exchange-api-3xzm7xgfmq-uk.a.run.app/health) checks
  whether the API process can respond. It returns HTTP 200 with
  `{"status":"ok"}` without querying PostgreSQL.
- [`GET /readyz`](https://exchange-api-3xzm7xgfmq-uk.a.run.app/readyz) checks
  whether PostgreSQL is reachable and exchange rates have been loaded. HTTP 200
  includes `latest_rate_date` (the newest rate date in the database) and
  `published_at` (when ingestion last published to the database). HTTP 503 means
  the database check failed or rates are missing. Use the returned dates to
  judge freshness.

## Design decisions and tradeoffs

### Never mix publication dates

Rates are published as USD-based quotes, so a rate between two currencies is
derived from two quotes. The API only combines quotes from the same publication
date: it finds the latest **common publication date** on or before the requested
date (today in UTC if omitted) and never blends rates from different days. The
response includes both `requested_date` and `effective_date`, so a caller can see
when the API used an earlier publication date. Rates are returned as decimal
strings to preserve PostgreSQL numeric precision and avoid float rounding.
Same-currency conversions return `"1"` and can have a null `effective_date`.
When the caller omits `requested_date`, the response returns it as null.

### Countries in, currencies resolved explicitly

The API takes ISO alpha-3 country codes, as the problem was framed. If a country
has more than one currency, the caller must choose one with `source_currency` or
`target_currency`, even if only one currently has published rates. I chose a 422
over a silent default because a guessed currency produces a plausible but wrong
rate, and that is worse than an error. Unknown countries and unavailable rates
return 404, and malformed or ambiguous input returns 422.

### A validated, atomic, replayable ingestion pipeline

Ingestion fetches the raw country and rate responses, archives them in GCS
using a create-only precondition, then reads the snapshot back, validates it, and
publishes everything in one transaction. Empty or
invalid data fails the run and leaves the last good database state untouched.
Consequences of this design:

- **Replayable:** a saved snapshot can be loaded without calling the sources, and
  replaying the current snapshot preserves the reference and rate data while
  refreshing `published_at`.
- **Safe against stale writers:** an advisory lock serializes writers, and a
  `captured_at` comparison rejects an older snapshot after a newer one has loaded, so
  a delayed job or old replay can't overwrite corrections.
- **Rebuildable:** a new database can be reconstructed by replaying snapshots in
  `captured_at` order.
- **Polite to upstream:** transient failures retry up to three times with
  exponential backoff and jitter, honoring `Retry-After` up to 60 seconds and
  failing the job rather than retrying too early.

### PostgreSQL for the service, DuckDB kept for the analysis

The original DuckDB pipeline and analysis are preserved in `assessment/` and
`scripts/`, and the service does not import them. The service uses PostgreSQL
because it needs the properties above: transactions, advisory locks, and
role-based grants. The original design is documented in [assessment/part2.md](assessment/part2.md).

### Least privilege, end to end

The API and ingestion job share one image but run as separate commands with
separate Google service accounts and database users. The API has read access to the
`mart` reporting schema. Ingestion has read and write access to `core` tables.
The permissions script revokes elevated Cloud SQL role membership where present.
Numbered migrations run separately from API startup. Each runtime service account
gets a Secret Manager grant for its own database password. The adopted Cloud Run
configuration disables the invoker IAM check and allows public access.

### Security checks in CI

The pipeline runs the test suite against disposable PostgreSQL 16, audits pinned
runtime dependencies with `pip-audit`, runs Bandit, and builds the container,
which runs as a non-root user. A security review found known advisories in
Starlette; I updated FastAPI and Starlette together and regenerated the exact lock
file. Documented in [docs/security.md](docs/security.md).

### Built to be cheap and honest about it

The adopted Cloud Run service configuration sets both the minimum and maximum
to one instance. The demo also uses an always-on Cloud SQL instance. The initial
Terraform adoption imported existing resources, including the twice-daily
scheduler, without changing them.
[Terraform adoption guide](infra/terraform/README.md)

### Known limitations

- Country-to-currency mappings are current reference data, not historical. Handling
  past currency changes would need an effective-dated reference model.
- Longer asset symbols such as `USDT` stay in raw snapshots but are excluded from
  the three-letter rate model, with a logged count.
- Footnote markers in the country source (e.g. `IMP[G]`) are stripped while
  keeping the distinct currency codes. I don't substitute GBP or AUD.
- Monitoring alerts and billing budgets are outside the current Terraform scope.
- The twice-daily scheduler was enabled in the November 30, 2026 live check.
  The job had successful executions, but the available records did not confirm
  that the scheduler triggered them. No job-level IAM binding was present.

## What I'd do next

- Manage alerts through Terraform and verify that the existing scheduler can
  invoke the ingestion job.
- Add an effective-dated country-to-currency model for historical accuracy.
- Add a CI secret scanner to complement the local audit.
- Add rate limiting to the existing public read-only API for easier evaluation.

## API deployment

A push to `main` runs tests, the dependency audit, Bandit, and a container build.
After those checks pass, GitHub Actions publishes the API image to Artifact
Registry and deploys its exact digest to Cloud Run. The workflow then checks
`/health`, `/readyz`, and `/openapi.json`.

The deployment job uses the GitHub `production` environment and authenticates to
Google Cloud through Workload Identity Federation. Terraform manages the service
configuration. GitHub Actions manages the API image, so releases require no
Terraform edits. The ingestion job keeps its separate image pin.

[Cloud deployment guide](docs/deployment.md#automatic-api-releases)

## Development and tests

Use Python 3.13 from the repository root. These commands are for PowerShell.

```powershell
python -m venv .venv-production
.\.venv-production\Scripts\Activate.ps1
python -m pip install -r requirements-production.lock
python -m pip install -e ".[dev]"
python -m pytest -q
```

The [local development guide](docs/local-development.md) also covers running
against an existing PostgreSQL server and enabling integration tests.

## Explore the repository

| Path | Contents |
| --- | --- |
| [src/exchange_rates/](src/exchange_rates/) | FastAPI service, ingestion commands, and database utilities |
| [database/](database/) | SQL migrations and permissions |
| [tests/](tests/) | Application and assessment tests |
| [assessment/](assessment/) | Original assessment, analysis notebooks, and DuckDB setup |
| [scripts/](scripts/) | Original DuckDB pipeline |

For more detail, see the [architecture](docs/architecture.md),
[cloud deployment guide](docs/deployment.md),
[ingestion and recovery runbook](docs/operations.md), and
[security review](docs/security.md).

The [Terraform adoption guide](infra/terraform/README.md) captures the existing
GCP resources with import-only planning and no automatic infrastructure changes.
