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
