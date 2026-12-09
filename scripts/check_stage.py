"""Check your work for one stage:   python scripts/check_stage.py 5

Stages 0-3 inspect Floci / the warehouse directly; stages 4-11 run that stage's dbt tests (the yml tests plus
the acceptance tests in dbt/tests/acceptance) and print one line per failed check; stage 12 runs everything.
A failure is information, not a verdict: each message says what to look at.  There are no marks.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

from src.common.config import aws_client, lake_bucket, warehouse_connect

PASS, FAIL = "PASS", "FAIL"


def report(results: list[tuple[bool, str, str]]) -> int:
    bad = 0
    for ok, what, hint in results:
        print(f" [{PASS if ok else FAIL}] {what}" + ("" if ok or not hint else f"\n          hint: {hint}"))
        bad += not ok
    print(f"\n{len(results) - bad}/{len(results)} checks passed.")
    return 1 if bad else 0


def stage0() -> list:
    r = subprocess.run([sys.executable, "scripts/doctor.py"])
    return [(r.returncode == 0, "scripts/doctor.py reports no required failures", "run `make doctor` and fix the first red line")]


def stage1() -> list:
    s3, bucket, out = aws_client("s3"), lake_bucket(), []
    try:
        s3.head_bucket(Bucket=bucket)
        out.append((True, f"bucket {bucket} exists", ""))
    except Exception:  # noqa: BLE001
        return [(False, f"bucket {bucket} exists", "write infra/lake.tf, then `make tf-apply`")]
    ver = s3.get_bucket_versioning(Bucket=bucket).get("Status")
    out.append((ver == "Enabled", "versioning is Enabled (the raw zone is never overwritten silently)", "aws_s3_bucket_versioning"))
    try:
        s3.get_public_access_block(Bucket=bucket)
        out.append((True, "public access block is configured", ""))
    except Exception:  # noqa: BLE001
        out.append((False, "public access block is configured", "aws_s3_bucket_public_access_block"))
    try:
        tags = {t["Key"]: t["Value"] for t in s3.get_bucket_tagging(Bucket=bucket)["TagSet"]}
        out.append(("Project" in tags and "Environment" in tags, "tagged with Project and Environment", "tags = { ... } on the bucket"))
    except Exception:  # noqa: BLE001
        out.append((False, "tagged with Project and Environment", "tags = { ... } on the bucket"))
    state = f"{os.environ.get('PROJECT', 'dukabora')}-tfstate"
    try:
        s3.head_bucket(Bucket=state)
        out.append((True, f"remote-state bucket {state} exists (infra/bootstrap)", ""))
    except Exception:  # noqa: BLE001
        out.append((False, f"remote-state bucket {state} exists (infra/bootstrap)", "make tf-bootstrap"))
    return out


def stage2() -> list:
    s3, bucket = aws_client("s3"), lake_bucket()
    try:
        keys = [o["Key"] for o in s3.list_objects_v2(Bucket=bucket, Prefix="raw/").get("Contents", [])]
    except Exception:  # noqa: BLE001
        return [(False, "raw zone readable", "finish stage 1 first")]
    out = [(len(keys) > 0, f"{len(keys)} raw objects landed", "make land DT=2026-01-01")]
    if keys:
        ok_layout = all("/ingest_date=" in k and k.endswith(".csv.gz") for k in keys)
        out.append((ok_layout, "every key follows raw/<source>/<entity>/ingest_date=YYYY-MM-DD/<batch>.csv.gz", "see config.raw_key"))
        head = s3.head_object(Bucket=bucket, Key=keys[0])
        meta = head.get("Metadata", {})
        out.append((all(k in meta for k in ("source-system", "batch-id", "sha256")), "objects carry lineage metadata", "source-system, batch-id, sha256"))
        manifests = [k for k in keys if k.endswith("_manifest.json") or "manifest" in k]
        out.append((len(manifests) > 0, "a per-batch manifest is landed next to the data (your stage 2 exercise)", "row counts + checksums"))
    return out


def stage3() -> list:
    out = []
    try:
        clusters = aws_client("redshift").describe_clusters()["Clusters"]
        out.append((len(clusters) > 0, "a Redshift cluster exists in Floci", "write infra/warehouse.tf and `make tf-apply` (or use the plain-Postgres fallback)"))
    except Exception:  # noqa: BLE001
        out.append((False, "Redshift API reachable in Floci", "see docs/troubleshooting.md"))
    try:
        with warehouse_connect() as conn:
            cur = conn.cursor()
            cur.execute("select count(*) from information_schema.tables where table_schema = 'bronze'")
            n = cur.fetchone()[0]
            out.append((n >= 4, f"{n} Bronze tables exist", "make load DT=2026-01-01"))
            cur.execute("select table_name from information_schema.tables where table_schema = 'bronze'")
            multi = []
            for (t,) in cur.fetchall():
                cur.execute(f"select count(*) from (select dwh_batch_id from bronze.{t} group by 1 having count(distinct dwh_load_date) > 1) x")
                if cur.fetchone()[0]:
                    multi.append(t)
            out.append((not multi, "no batch was loaded twice without being replaced (idempotent loader)",
                        f"delete-by-batch in one transaction; affected: {', '.join(multi)}; `make reset-bronze` then reload"))
            cur.execute("select to_regclass('audit.load_log')")
            has_log = cur.fetchone()[0] is not None
            out.append((has_log, "audit.load_log exists (one row per batch loaded)", "create it in the loader"))
    except Exception as err:  # noqa: BLE001
        out.append((False, f"warehouse reachable ({err.__class__.__name__})", "check DWH_* in .env; make doctor"))
    return out


def dbt_stage(stage: int) -> list:
    """Build this stage's models and tests (plus everything upstream of them) and explain every failure."""
    cmd = ["scripts/dbt.sh", "build", "--select", f"+tag:stage{stage}", "--store-failures", "--quiet"]
    if stage == 9:
        # dbt recreates tables, which silently drops their grants -- so: build, THEN apply your governance script, THEN test it.
        cmd += ["--exclude", "tag:governance"]
        subprocess.run(cmd, capture_output=True, text=True)
        applied = subprocess.run([sys.executable, "scripts/run_sql_file.py", "warehouse/governance.sql"], capture_output=True, text=True)
        if applied.returncode:
            return [(False, "warehouse/governance.sql runs without error", (applied.stderr or applied.stdout).strip().splitlines()[-1][:300])]
        cmd = ["scripts/dbt.sh", "test", "--select", "tag:governance", "--store-failures", "--quiet"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    out = [(r.returncode == 0, f"dbt build --select +tag:stage{stage}  (models, tests, acceptance tests)",
            "" if r.returncode == 0 else "the failures are listed below; fix the first one and run again")]
    if r.returncode == 0:
        return out
    results_file = Path("dbt/target/run_results.json")
    if not results_file.exists():
        print(r.stdout[-3000:], r.stderr[-1500:])
        return out
    results = json.loads(results_file.read_text())["results"]
    with warehouse_connect() as conn:
        cur = conn.cursor()
        for res in results:
            if res["status"] not in ("fail", "error"):
                continue
            name = res["unique_id"].split(".")[2]
            kind = res["unique_id"].split(".")[0]
            if kind != "test":
                msg = " ".join((res.get("message") or "").split())[:300]
                out.append((False, f"model {name} did not build: {msg}", "read the SQL error; `make dbt-run M=" + name + "` reruns just this model"))
                continue
            if name.startswith("stage"):
                cur.execute("select table_schema from information_schema.tables where table_schema like '%%dbt_test__audit' and table_name = %s", (name,))
                found = cur.fetchone()
                if found:
                    cur.execute(f'select * from "{found[0]}"."{name}" limit 15')
                    for row in cur.fetchall():
                        out.append((False, " | ".join(str(v) for v in row), f"acceptance test {name}"))
                    continue
            out.append((False, f"test {name}: {res.get('failures')} failing row(s)" if res["status"] == "fail" else f"test {name}: {res.get('message')}",
                        "dbt-test " + name))
    return out


def stage12() -> list:
    r = subprocess.run(["scripts/dbt.sh", "build", "--quiet"], capture_output=True, text=True)
    out = [(r.returncode == 0, "dbt build (every model, test, unit test and acceptance test)", "run `make dbt-build` and read the first failure")]
    f = subprocess.run(["scripts/dbt.sh", "source", "freshness", "--quiet"], capture_output=True, text=True)
    out.append((f.returncode == 0, "dbt source freshness", "sources should have been loaded in the last 36 hours -- reload a day or change the threshold on purpose"))
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("stage", type=int, choices=range(0, 13))
    a = ap.parse_args()
    print(f"Checking stage {a.stage}\n")
    if a.stage == 0:
        res = stage0()
    elif a.stage == 1:
        res = stage1()
    elif a.stage == 2:
        res = stage2()
    elif a.stage == 3:
        res = stage3()
    elif a.stage == 12:
        res = stage12()
    else:
        res = dbt_stage(a.stage)
    return report(res)


if __name__ == "__main__":
    sys.exit(main())
