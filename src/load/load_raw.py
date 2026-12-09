"""Load one ingest date from the lake's raw zone into the warehouse's Bronze schema.

    python -m src.load.load_raw --dt 2026-03-02

Bronze rules (module Part 12.3): keep the source columns exactly as received (all TEXT), add
technical ``dwh_`` columns, no cleaning, no de-duplication, no business logic.

Table naming (Part 14.4):  bronze.<source>_<entity>   e.g. bronze.pos_sales

------------------------------------------------------------------------------------------------
EXERCISE (stage 3) -- this loader is deliberately naive. Run ``make load DT=2026-01-01`` twice and
look at the row counts. Then fix it so that re-running a batch *replaces* that batch (delete the rows
with the same dwh_batch_id and insert again, in one transaction) and records every run in
``audit.load_log``. Appendix B #5 of the module explains why TRUNCATE is the wrong fix.
------------------------------------------------------------------------------------------------
"""
from __future__ import annotations

import argparse
import csv
import gzip
import io
import re

from botocore.exceptions import ClientError

from src.common.config import (DEFAULT_SOURCES, SOURCES, aws_client, batch_id, bronze_table, get_logger, lake_bucket,
                               raw_key, warehouse_connect)

log = get_logger("load")
IDENT = re.compile(r"^[a-z_][a-z0-9_]*$")


def create_bronze_table(cur, table: str, columns: list[str]) -> None:
    cols = ",\n  ".join(f"{c} TEXT" for c in columns)
    cur.execute(
        f"""
        CREATE TABLE IF NOT EXISTS {table} (
          bronze_row_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
          {cols},
          dwh_load_date     TIMESTAMPTZ  NOT NULL DEFAULT now(),
          dwh_batch_id      VARCHAR(100) NOT NULL,
          dwh_source_system VARCHAR(50)  NOT NULL,
          dwh_source_file   TEXT
        )"""
    )


def load_object(conn, s3, bucket: str, source: str, entity: str, dt: str) -> int:
    key = raw_key(source, entity, dt)
    try:
        obj = s3.get_object(Bucket=bucket, Key=key)
    except ClientError as err:
        if err.response["Error"]["Code"] in ("NoSuchKey", "404"):
            log.info("no file for %s.%s on %s", source, entity, dt)
            return 0
        raise

    data = gzip.decompress(obj["Body"].read())
    header = next(csv.reader(io.StringIO(data.split(b"\n", 1)[0].decode("utf-8"))))
    if not all(IDENT.match(c) for c in header):
        raise ValueError(f"unexpected column names in {key}: {header}")

    table = bronze_table(source, entity)
    with conn.cursor() as cur:
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze")
        create_bronze_table(cur, table, header)
        col_list = ", ".join(header)
        cur.execute(f"CREATE TEMP TABLE _buf (_n BIGINT GENERATED ALWAYS AS IDENTITY, {', '.join(c + ' TEXT' for c in header)}) ON COMMIT DROP")
        with cur.copy(f"COPY _buf ({col_list}) FROM STDIN WITH (FORMAT csv, HEADER true)") as copy:
            for i in range(0, len(data), 1 << 16):
                copy.write(data[i : i + (1 << 16)])
        cur.execute(
            f"""INSERT INTO {table} ({col_list}, dwh_batch_id, dwh_source_system, dwh_source_file)
                SELECT {col_list}, %s, %s, %s FROM _buf ORDER BY _n""",
            (batch_id(source, dt), source, key),
        )
        n = cur.rowcount
    conn.commit()
    log.info("%-22s %6d rows  (batch %s)", table, n, batch_id(source, dt))
    return n


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--dt", required=True)
    ap.add_argument("--sources", default=",".join(DEFAULT_SOURCES))
    a = ap.parse_args()

    s3, bucket = aws_client("s3"), lake_bucket()
    with warehouse_connect() as conn:
        total = sum(load_object(conn, s3, bucket, s, e, a.dt)
                    for s in [x.strip() for x in a.sources.split(",") if x.strip()] for e in SOURCES[s])
    log.info("loaded %d rows for %s", total, a.dt)


if __name__ == "__main__":
    main()
