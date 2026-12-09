"""Land one ingest date of source extracts in the lake's raw zone (module appendix A.9 pattern).

    python -m src.ingest.upload_raw --dt 2026-03-02

Key layout   raw/<source>/<entity>/ingest_date=YYYY-MM-DD/<batch_id>.csv.gz
Lineage      travels with the object as metadata (source-system, batch-id, extracted-at, sha256).
Idempotent   re-running the same date overwrites the same keys.

EXERCISE (stage 2): add a per-batch manifest (row counts + checksums) next to the files and make the
loader refuse a batch whose counts do not match. See docs/stages/02-landing-raw-data.md.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
from datetime import datetime, timezone
from pathlib import Path

from botocore.exceptions import ClientError

from src.common.config import DEFAULT_SOURCES, SOURCES, aws_client, batch_id, get_logger, lake_bucket, raw_key

log = get_logger("ingest")


def land_file(s3, bucket: str, local_path: Path, source: str, entity: str, dt: str) -> str:
    body = gzip.compress(local_path.read_bytes(), mtime=0)  # mtime=0 keeps the bytes (and sha256) stable
    key = raw_key(source, entity, dt)
    s3.put_object(
        Bucket=bucket,
        Key=key,
        Body=body,
        ContentType="text/csv",
        ContentEncoding="gzip",
        Metadata={
            "source-system": source,
            "batch-id": batch_id(source, dt),
            "extracted-at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "sha256": hashlib.sha256(body).hexdigest(),
        },
    )
    return key


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--dt", required=True, help="ingest date, e.g. 2026-03-02")
    ap.add_argument("--sources", default=",".join(DEFAULT_SOURCES), help="comma separated; add 'ecom' in stage 8")
    ap.add_argument("--source-dir", default="data/extracts")
    a = ap.parse_args()

    s3, bucket, landed = aws_client("s3"), lake_bucket(), 0
    for source in [s.strip() for s in a.sources.split(",") if s.strip()]:
        for entity in SOURCES[source]:
            path = Path(a.source_dir) / source / entity / f"ingest_date={a.dt}" / f"{batch_id(source, a.dt)}.csv"
            if not path.exists():
                log.info("nothing published for %s.%s on %s (reference files only appear on day one)", source, entity, a.dt)
                continue
            try:
                key = land_file(s3, bucket, path, source, entity, a.dt)
            except ClientError as err:
                if err.response["Error"]["Code"] == "NoSuchBucket":
                    raise SystemExit(f"Bucket {bucket!r} does not exist yet. Did you finish stage 1 (terraform apply)?") from err
                raise
            log.info("landed s3://%s/%s", bucket, key)
            landed += 1
    log.info("%d file(s) landed for %s", landed, a.dt)


if __name__ == "__main__":
    main()
