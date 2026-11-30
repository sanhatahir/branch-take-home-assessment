# Country exchange rates

A FastAPI service and replayable PostgreSQL ingestion pipeline, evolving from the
Branch data engineering assessment by Sanha Tahir.

The demo targets GCP project `exchange-rate-demo` in `us-east4`. Cloud Run IAM
authenticates API callers. Separate runtime identities and PostgreSQL users serve
reporting data and publish ingestion updates. Cloud resources are configured
manually through the Console; the build configuration only produces an image.

## Development

From the repository root, using Python 3.13:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-production.lock
python -m pip install -e ".[dev]"
python -m pytest -q
```

With Docker available, `docker compose up --build -d` starts the local database,
initializes its schema and users, and serves the API on localhost:8080.
See [local development](docs/local-development.md) to fetch and load data.

## Documentation

- [Architecture](docs/architecture.md)
- [API contract](docs/api.md)
- [Local development and tests](docs/local-development.md)
- [Manual cloud deployment](docs/deployment.md)
- [Ingestion, replay, and recovery](docs/operations.md)
- [Security review and checks](docs/security.md)
- [Original assessment and Part 1 setup](assessment/README.md)

## Layout

```text
src/exchange_rates/     API, ingestion, database utilities
database/migrations/   Ordered, checksum-verified SQL migrations
database/permissions.sql
tests/unit/            Application tests with isolated boundaries
tests/integration/     Disposable PostgreSQL integration tests
tests/test_*.py        Original Part 1 tests
docs/                  Application documentation
assessment/            Original write-up and exploratory notebooks
scripts/               Preserved Part 1 DuckDB pipeline
data/                  Ignored local snapshots and warehouse
```

`pyproject.toml`, `Dockerfile`, `compose.yaml`, and `cloudbuild.yaml` live at the
repository root. Run build and development commands from here. Application entry
points are `exchange-api`, `exchange-ingest`, and `exchange-migrate`; their
equivalent `python -m exchange_rates...` commands are documented in the guides.

The initial SQL migration preserves the schema already applied in Cloud SQL.
No cloud changes or data reload are needed for this repository reorganization.
