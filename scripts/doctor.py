"""Check that your machine and the lab are ready.   python scripts/doctor.py [--wait 60]

Run it any time something feels off: it names the failing piece and the fix, in the order you would hit them.
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import time
import urllib.request

OK, BAD, WARN = "✓", "✗", "!"


def line(mark: str, what: str, hint: str = "") -> None:
    print(f" {mark} {what}" + (f"\n     -> {hint}" if hint and mark != OK else ""))


def have(cmd: str) -> bool:
    return shutil.which(cmd) is not None


def floci_up(endpoint: str) -> bool:
    try:
        urllib.request.urlopen(endpoint, timeout=2)  # any HTTP answer (even 4xx) means the emulator is listening
        return True
    except urllib.error.HTTPError:
        return True
    except Exception:  # noqa: BLE001
        return False


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--wait", type=int, default=0, help="seconds to wait for Floci to come up")
    a = ap.parse_args()
    failures = 0

    print("Tools")
    ok = sys.version_info >= (3, 11)
    line(OK if ok else BAD, f"Python {sys.version.split()[0]}", "Python 3.11+ is needed")
    failures += not ok
    for mod in ("boto3", "psycopg", "dbt"):
        try:
            __import__(mod)
            line(OK, f"python package {mod}")
        except ImportError:
            line(BAD, f"python package {mod} missing", "run: make setup")
            failures += 1
    docker_ok = have("docker") and subprocess.run(["docker", "info"], capture_output=True).returncode == 0
    line(OK if docker_ok else BAD, "Docker daemon reachable", "start Docker Desktop / the docker service")
    failures += not docker_ok
    tf = "terraform" if have("terraform") else ("tofu" if have("tofu") else None)
    line(OK if tf else BAD, f"Terraform-compatible CLI ({tf})" if tf else "terraform / tofu not found",
         "install Terraform >= 1.6 or OpenTofu >= 1.6 (stage 1)")
    failures += not tf

    print("Configuration")
    if os.path.exists(".env"):
        line(OK, ".env present")
    else:
        line(BAD, ".env missing", "run: make setup   (copies .env.example)")
        failures += 1
    endpoint = os.environ.get("AWS_ENDPOINT_URL", "http://localhost:4566")
    if not os.environ.get("AWS_ENDPOINT_URL"):
        line(WARN, "AWS_ENDPOINT_URL not set in this shell", "use `make doctor` (loads .env) or `scripts/env.sh python scripts/doctor.py`")

    print("Floci")
    deadline = time.time() + a.wait
    up = floci_up(endpoint)
    while not up and time.time() < deadline:
        time.sleep(2)
        up = floci_up(endpoint)
    line(OK if up else BAD, f"Floci answering at {endpoint}", "run: make up   (then wait a few seconds)")
    failures += not up

    if up:
        try:
            from src.common.config import aws_client, lake_bucket

            buckets = [b["Name"] for b in aws_client("s3").list_buckets()["Buckets"]]
            line(OK, "S3 API works")
            lake = lake_bucket()
            line(OK if lake in buckets else WARN, f"lake bucket {lake} " + ("exists" if lake in buckets else "not created yet"),
                 "expected until stage 1 is done")
            try:
                clusters = aws_client("redshift").describe_clusters()["Clusters"]
                line(OK if clusters else WARN, f"Redshift clusters: {[c['ClusterIdentifier'] for c in clusters] or 'none yet'}",
                     "expected until stage 3 is done")
            except Exception as err:  # noqa: BLE001
                line(WARN, f"Redshift API not usable yet ({err.__class__.__name__})", "see docs/troubleshooting.md")
        except Exception as err:  # noqa: BLE001
            line(BAD, f"AWS API call failed: {err}", "check AWS_ENDPOINT_URL / credentials in .env")
            failures += 1

    print()
    print("All required checks passed." if not failures else f"{failures} required check(s) failed -- fix them top to bottom.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
