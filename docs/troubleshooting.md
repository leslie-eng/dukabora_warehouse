# Troubleshooting

Start with `make doctor`: it names the failing piece in the order you would hit it.

## First-run checklist (read this once)

This lab was built and tested against a plain PostgreSQL and a Python S3 stand-in. It has not been run against a live Floci
container or a real Terraform binary. These are the places a first run is most likely to surprise you. Each is **part of
the exercise**: note what you saw in your journal.

| Step | Risk | If it happens |
|---|---|---|
| `make up` | `docker compose` cannot mount the Docker socket, or `user: root` is refused | check Docker Desktop settings; on Linux your user must reach `/var/run/docker.sock` |
| `terraform init` (stage 1) | provider download needs the internet once | run `terraform init` on a network that can reach registry.terraform.io |
| `terraform apply` for S3 | a sub-resource (encryption, lifecycle, public access block) is not implemented in your Floci version | `terraform plan` shows it; comment that resource out, record *why* in your journal, and check `make check STAGE=1` for what still passes |
| `aws_redshift_cluster` (stage 3) | the provider's create/wait loop may expect fields Floci does not return | plan B below |
| Redshift endpoint | the port is **not** 5439: Floci assigns one from its proxy range (7100-7199 by default) | `scripts/warehouse_env.py` reads it from `DescribeClusters`; or `make sql Q="select 1"` |
| `dbt` connection | the database is always `dev` | `DWH_DBNAME=dev` in `.env` |
| Persistence | data vanishes on `docker compose down -v` | `down` keeps the volume; `down -v` deletes it |

## Plan B for the warehouse

1. Create the cluster without Terraform:
   ```bash
   scripts/env.sh python - <<'PY'
   import os
   from src.common.config import aws_client
   aws_client("redshift").create_cluster(
       ClusterIdentifier=os.environ.get("WAREHOUSE_CLUSTER_ID") or f"{os.environ.get('PROJECT', 'dukabora')}-{os.environ.get('ENVIRONMENT', 'dev')}-dwh", NodeType="dc2.large", MasterUsername=os.environ["DWH_USER"],
       MasterUserPassword=os.environ["DWH_PASSWORD"], DBName="dev", ClusterType="single-node")
   PY
   ```
2. Or skip the emulated Redshift: `docker compose --profile plain up -d postgres`, then set `DWH_HOST=localhost`, `DWH_PORT=5439`
   in `.env`. Everything after stage 3 is identical.

Either way, write down in the journal what Terraform could and could not manage.

## Common errors

| Symptom | Likely cause | Fix |
|---|---|---|
| `Missing environment variable DWH_PASSWORD` | `.env` not loaded | use `make ...` or `scripts/env.sh <command>` |
| `NoSuchBucket` when landing | stage 1 not applied | `make tf-apply`, then `make check STAGE=1` |
| `Cannot find Redshift cluster` | stage 3 not applied, or wrong `WAREHOUSE_CLUSTER_ID` | `make doctor` lists the clusters Floci has |
| dbt: `relation "bronze.pos_sales" does not exist` | Bronze not loaded | `make ingest FROM=2026-01-01 TO=2026-04-30` |
| dbt: `Env var required but not provided: 'PII_SALT'` | missing `PII_SALT` | set it in `.env` (use `make dbt-*`, not bare `dbt`) |
| A stage check says a model "did not build" | SQL error in your model | the message includes the database error; `make dbt-run M=<model>` repeats it |
| Rows doubled in Bronze | the stage 3 loader still appends | fix the loader, `make reset-bronze`, reload |
| Grants disappear after `dbt build` | dbt recreates tables | re-run `make governance` after builds (stage 9 explains the permanent fix) |
| `unique` test fails on a Type 2 key | key built from the business key only | include `effective_from` |

## Pin things once it works

`image: floci/floci:latest` is convenient for a lab and fragile for anything else. When your lab works, replace `latest` with the
exact version you ran (`docker inspect floci | grep Image`) and note it in your journal.
