# Country Exchange Rates

Look up exchange rates between countries using their ISO alpha-3 codes. This
project by Sanha Tahir includes a FastAPI service, a replayable PostgreSQL
ingestion pipeline, and the original Branch assessment built with DuckDB.

## Try the API in Swagger UI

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

## How it works

The ingestion pipeline fetches country reference data and USD-based rates, then
loads them into PostgreSQL. The API calculates cross-rates using source and
target rates from the same publication date. The GCP deployment uses Cloud Run
IAM for caller authentication and separate database roles for API reads and
ingestion writes.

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
