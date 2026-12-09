"""Shared configuration: sources, naming conventions, AWS clients and the warehouse connection.

Naming follows the LuxDevHQ Module 06 conventions (Part 14):
  * Bronze tables are ``<source>_<entity>`` (``bronze.pos_sales``)
  * technical columns carry the ``dwh_`` prefix
  * batch ids look like ``pos_20260302_01``
"""
from __future__ import annotations

import logging
import os
from datetime import date

import boto3
from botocore.config import Config

# source system -> entities it publishes.  Bronze table = f"{source}_{entity}".
SOURCES: dict[str, list[str]] = {
    "pos": ["sales"],
    "crm": ["customers"],
    "erp": ["products", "branches"],
    "inv": ["stock_levels"],
    "ecom": ["orders", "order_lines"],  # arrives in stage 8 ("a new source appears")
}
DEFAULT_SOURCES: tuple[str, ...] = ("pos", "crm", "erp", "inv")

# ``erp.branches`` is a reference file: it is only published on the first day.
FIRST_DAY_ONLY = {("erp", "branches")}


def batch_id(source: str, dt: date | str) -> str:
    """``pos_20260302_01`` -- one batch per source per ingest date."""
    d = date.fromisoformat(dt) if isinstance(dt, str) else dt
    return f"{source}_{d:%Y%m%d}_01"


def raw_key(source: str, entity: str, dt: date | str) -> str:
    """Object key in the lake's raw zone (module appendix A.9 layout)."""
    d = date.fromisoformat(dt) if isinstance(dt, str) else dt
    return f"raw/{source}/{entity}/ingest_date={d.isoformat()}/{batch_id(source, d)}.csv.gz"


def bronze_table(source: str, entity: str) -> str:
    return f"bronze.{source}_{entity}"


def get_logger(name: str) -> logging.Logger:
    logging.basicConfig(level=os.environ.get("LOG_LEVEL", "INFO"), format="%(asctime)s %(levelname)-7s %(name)s: %(message)s")
    return logging.getLogger(name)


def env(name: str, default: str | None = None) -> str:
    value = os.environ.get(name, default)
    if value is None:
        raise SystemExit(f"Missing environment variable {name}. Copy .env.example to .env and check the values.")
    return value


def lake_bucket() -> str:
    return env("LAKE_BUCKET", f"{env('PROJECT', 'dukabora')}-{env('ENVIRONMENT', 'dev')}-lake")


def aws_client(service: str):
    """boto3 client pointed at Floci (or real AWS when AWS_ENDPOINT_URL is unset)."""
    kwargs = {"region_name": os.environ.get("AWS_DEFAULT_REGION", "us-east-1")}
    endpoint = os.environ.get("AWS_ENDPOINT_URL")
    if endpoint:
        kwargs["endpoint_url"] = endpoint
    if service == "s3":
        kwargs["config"] = Config(s3={"addressing_style": "path"})
    return boto3.client(service, **kwargs)


def warehouse_connect():
    """Open a psycopg connection to the warehouse (Floci's Redshift = real PostgreSQL)."""
    import psycopg

    return psycopg.connect(
        host=env("DWH_HOST"),
        port=int(env("DWH_PORT")),
        user=env("DWH_USER"),
        password=env("DWH_PASSWORD", ""),
        dbname=env("DWH_DBNAME", "dev"),
        autocommit=False,
    )
