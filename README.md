# Country Exchange Rates

**Author**: Sanha Tahir\
**Contact**: [sanha.tahir@gmail.com](mailto:sanha.tahir@gmail.com)

Hi!

Thank you for taking the time to look through this project - hope you learn something new or useful!

This project came about as part of an application, but pretty soon morphed into a whole thing. The main thing this pipeline answers (end-to-end) is: "On day X, what was the exchange rate between the currencies of two countries?" 

On the whole, the  project includes a (adopted) Terraform set up, a replayable PostgreSQL ingestion pipeline, FastAPI service.

## TL;DR Quick Start: 

Open the [hosted Swagger Docs](https://exchange-api-3xzm7xgfmq-uk.a.run.app/docs)
to try the public demo. Expand `GET /v1/exchange-rate`, select **Try it out**,
enter `PER` and `AUS` as the source and target countries, and select **Execute**.

All [API endpoints](docs/api.md) are public over HTTPS and require no sign-in.
Separate permissions govern database access, secrets, ingestion, and deployment.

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


## List of contents: 

1. Overall architecture 
2. Repo structure 
3. Design decisions and trade-offs
4. Examples for you to try 

## 1. Overall architecture 

The project runs a Python 3.13 ingestion pipeline and a FastAPI service, on Google Cloud. Both use the same Docker image; ingestion runs as Cloud Run job and the API as a Cloud Run service. Both connect to CloudSQL for PostgreSQL though separate service accounts and DB users.

The project is divided into two sections in a sense:
   1. Ingestion pipeline, from source to marts (Cloud Scheduler, Cloud Run, Cloud Build, Cloud SQL)
   2. FastAPI service (Cloud SQL) 

### 1.1: Ingestion pipeline: 
#### 1.1.a: Sources:

1. Countries information: Data from courtries is pulled from this [endpoint](https://countries.dev/docs), calling in country code (Alpha-3), name, capital and population as well as their currencies. 
   * _Note: Only the currency information is exposed via the API._

2. Exchange rate information: This information is pulled from the [Franfurter API](https://frankfurter.dev/), that requests base=USD currency exchanges. 

      Additional notes: 
      1. Both ingestions have their own scripts that utilize a set of shared utilities. 
      2. Both ingestions are atomic in order to preserve previous data in case of a failed run. 

#### 1.1.b: Ingestion: 

Cloud Scheduler triggers the ingestion job twice a day, fetching country-to-currency mappings and the exchange rates, storing it in Google Cloud Storage. The ingestion job validates both datasets and publishes them to PostgreSQL in a single transaction.

For more details, please see this [markdown explaining the process](https://github.com/sanhatahir/branch-take-home-assessment/blob/main/assessment/part1.md). 

### 1.2: API Serice: 
FastAPI, served by Uvicorn, provides the exchange-rate endpoint and interactive Swagger docs, using a psycopg connection pool to query a PostgreSQL reporting view that combines the tables from the ingestion as needed. 

The API requires the following parameters: 
1. Source Country
2. Target Country 

Additional parameters include:
1. Source/target currency: If a country has more than one currency, one can specify the one they're looking to fetch data on.
2. Date: A particular date for which they're looking for information. If no data is available for the date, the API returns most recent available data before the given date (and providing both dates in the response.)


OVerall, the architecture looks like this: 

```mermaid
flowchart TD
    Scheduler["Cloud Scheduler · twice daily"]
    Job["Cloud Run Job · Python ingestion"]
    Sources["Countries and Frankfurter APIs"]
    GCS["GCS · raw JSON snapshots"]
    Transform["Transform saved JSON"]
    Tables["Cloud SQL PostgreSQL · core tables"]
    View["Nonmaterialized reporting view · cross-rate calculation"]
    API["Cloud Run · FastAPI"]
    Customer["Customer"]
    Monitor["Cloud Logging and Monitoring"]

    Scheduler -->|Trigger| Job
    Job -->|Fetch with timeouts and retries| Sources
    Sources -->|JSON responses| Job
    Job -->|Save| GCS
    GCS -->|Read or replay| Transform
    Transform -->|Upsert in one transaction| Tables

    Customer -->|Public HTTPS request| API
    API -->|Parameterized query · connection pool| View
    Tables -->|Underlying data| View
    View -->|Rate and effective date| API
    API -->|JSON response| Customer

    Job -.->|Run status and counts| Monitor
    API -.->|Latency and errors| Monitor
    Tables -.->|Data freshness| Monitor
```

##### 1.2.1. Health and readiness

- [`GET /health`](https://exchange-api-3xzm7xgfmq-uk.a.run.app/health) checks
  whether the API process can respond. It returns HTTP 200 with
  `{"status":"ok"}` without querying PostgreSQL.
- [`GET /readyz`](https://exchange-api-3xzm7xgfmq-uk.a.run.app/readyz) checks
  whether PostgreSQL is reachable and exchange rates have been loaded. HTTP 200
  includes `latest_rate_date` (the newest rate date in the database) and
  `published_at` (when ingestion last published to the database). HTTP 503 means
  the database check failed or rates are missing. Use the returned dates to
  judge freshness.

  For more details, please see [this md file](https://github.com/sanhatahir/branch-take-home-assessment/blob/main/assessment/part2.md).


### 1.3: Infra and delivery:

   1. **Terraform** manages the Google Cloud infra and the TF state is stored in Google Cloud. 
   2. **Secret Manager** stores separate DB credentials got API and Ingestion service accounts. 
   3. **Cloud Monitoring** tracks failures and API errors 
   4. **Cloud Build** builds and pushes the Docker image to Artifact registry. 
   5. **Github Actions** runs a workflow to deplot the image by digest. 


## 2. Repo structure

The deployed application lives in `src/exchange_rates/`. SQL, infrastructure, tests, and the original take-home assessment each have their own directories.

| Path | What’s inside |
| --- | --- |
| `src/exchange_rates/api/` | FastAPI routes for exchange-rate queries, health, and readiness. |
| `src/exchange_rates/ingestion/` | Source clients, snapshot and replay commands, data validation, and transactional publication to PostgreSQL. |
| `src/exchange_rates/database/` | Shared PostgreSQL connection configuration and the migration runner. |
| `database/` | SQL migrations that define the schema and reporting views, plus database grants and local user setup. |
| `infra/terraform/` | Google Cloud infrastructure for the API and ingestion job, including scheduling, storage, IAM, and monitoring. |
| `.github/workflows/` | GitHub Actions workflows for testing, Terraform validation, and releases. |
| `tests/` | Unit tests and PostgreSQL integration tests covering the API and ingestion pipeline. |
| `assessment/` and `scripts/` | The original take-home write-ups and notebooks, alongside the scripts used for the assessment pipeline. |
| `docs/` | Guides for local development, the API contract, deployment, and operations. |

The root `Dockerfile` builds the shared image for the API and ingestion job. `compose.yaml` starts the API and PostgreSQL locally, and `cloudbuild.yaml` defines the Google Cloud Build configuration.


### Python requirements

- `requirements.txt` installs Requests and DuckDB for the original assessment pipeline.
- `requirements-dev.txt` adds pytest to the original assessment dependencies.
- `requirements-production.txt` installs the current application in editable mode using the dependencies declared in `pyproject.toml`.
- `requirements-production.lock` pins the runtime dependency versions used by the Docker build.
- `requirements-production-dev.txt` installs the pinned runtime dependencies and adds the editable application with its development extras for local development and CI.


## 3. Design decisions and trade-offs: 

To be added! 


## 4. Examples for you to try: 

### 4.1 Basic examples: 
Use 'PER' and 'AUS'

### 4.2 Countries with more than one currency: 
The API requires only the country code to work. It will pick up the official currency for those countries, but what about cases when a country has more than 1 currency? 

Take for example, the State of Palestine, which reports 3 currencies (add all 3)? 

In that case, the API response will tell you all three currencies and you can specify the one you're looking for into the corresponding currency parameter, and voila! 


### 4.3 Timezone differences: 

The API uses the exchange-rate provider’s publication date for both countries, regardless of their local time zones. If you request a specific date, the API returns the latest rate published on or before that date. The response includes effective_date so you can see which day’s rate you got.

For example, if it’s already Tuesday in Australia and still Monday in Peru, a PER → AUS request for Tuesday returns Monday’s rate if Monday is the latest available publication. If you leave requested_date blank, the API uses the latest available rate as of today in UTC.
