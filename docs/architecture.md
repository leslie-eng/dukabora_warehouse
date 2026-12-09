# Architecture

## Layers and schemas (module Part 12 and Part 14.3)

| Schema | Holds | Written by | Read by |
|---|---|---|---|
| `bronze` | raw source copies, every source column as TEXT, plus `dwh_` technical columns | the Python loader | data engineers |
| `silver` | typed, standardised, de-duplicated source entities (`silver.pos_sales`, `silver.crm_customers`, ...) | dbt | data engineers |
| `quarantine` | rows Silver rejected, with the reasons (`quarantine.pos_sales`) | dbt | the POS support team |
| `gold` | the Kimball star: `dim_*`, `fact_*`, the analyst-safe view, OBT | dbt | analysts, BI |
| `scd_lab` | the SCD Type 0-6 experiments and the as-was fact | dbt (your exercises) | you |
| `edw` | the Inmon normalised enterprise warehouse | dbt | dependent marts |
| `mart_sales` | dependent marts (built only from `edw`) and the reconciliation | dbt | analysts |
| `mart_finance` | an *independent* mart, built straight from Bronze (the anti-pattern) | dbt | to be argued about |
| `audit` | one row per batch loaded (`audit.load_log`, stage 3) | the Python loader | operators |
| `ref` | small reference seeds (county to region, fixed-date holidays) | `dbt seed` | models |

## Naming (Part 14)

Tables: Bronze and Silver `<source>_<entity>`; Gold `dim_` / `fact_` / `agg_` + plural entity (`dim_customers`).
Keys: `<entity>_key` (singular) is the warehouse surrogate; `<entity>_id` is the source business identifier.
Technical columns start `dwh_`. Booleans start `is_` / `has_`. Dates end `_date`, timestamps `_at`. SCD columns are always
`effective_from`, `effective_to`, `is_current`. dbt model files are named after their table; where a Silver model's
file name carries a `silver_` prefix (so dbt names stay unique across layers), an `alias` gives the table its standard name.

## Data flow

```
generate.py --> data/extracts/<source>/<entity>/ingest_date=D/<batch>.csv
upload_raw  --> s3://<project>-<env>-lake/raw/<source>/<entity>/ingest_date=D/<batch>.csv.gz   (+ lineage metadata)
load_raw    --> bronze.<source>_<entity>        (batch-scoped, idempotent after stage 3, logged in audit.load_log)
dbt         --> silver.*  /  quarantine.*
            --> gold.* (Kimball)      --> scd_lab.*
            --> edw.* --> mart_sales.* (Inmon)
            --> mart_finance.* straight from bronze (independent)
            --> mart_sales.edw_vs_kimball_reconciliation   (all three side by side)
```

## Decisions worth knowing (and arguing with)

1. **Warehouse engine: Floci's Redshift cluster + `dbt-postgres`.** Floci emulates the Redshift API by running a real
   PostgreSQL container, so the Postgres adapter is the honest choice. The alternative (Athena over S3 via Floci's DuckDB
   sidecar) is a good stage-11 stretch but has less mature dbt support. If the emulated cluster misbehaves, `compose.yaml`
   has a plain PostgreSQL service (profile `plain`) and nothing else in the lab changes.
2. **Hash surrogate keys** (`md5` of the business key, plus `effective_from` for versions). They survive full rebuilds and
   need no lookup of existing keys, which is exactly the failure the module's Appendix B #3 warns about with
   `ROW_NUMBER()`. The module prefers identity columns; the trade-off is stage 5's journal question.
3. **Silver keeps daily snapshots of CRM and ERP products** (grain = entity x snapshot date) instead of collapsing to
   "latest". History can only be rebuilt from what Silver kept. Gold and the EDW decide what to do with it.
4. **Text standardisation happens in Silver, before any change detection.** An upper-case CRM day would otherwise
   create fake SCD Type 2 versions (the stage 6 integrity test catches this).
5. **Pseudonymise early.** The salted hash of the E.164 phone number is computed in Silver; raw numbers stay in Bronze,
   which only engineers can read. A salted hash is still personal data (Part 15), so the salt is configuration, not code.
6. **Reconciliation is a test, not a hope**: `Bronze = Silver + quarantined + duplicates removed`, and
   `Kimball = Inmon` to the cent.
7. **Independent mart as a built-in counter-example.** It is cheap, fast, and wrong in three measurable ways.

## What a real deployment would add

Orchestration (Airflow, Dagster, or dbt Cloud), alerting, a secrets manager instead of `.env`, column-level security or
dynamic masking in the warehouse, Redshift distribution/sort keys and `COPY` from S3 with an IAM role, a catalogue and
lineage tool, backups and disaster recovery, cost controls, and real CI with a throwaway warehouse per pull request.
