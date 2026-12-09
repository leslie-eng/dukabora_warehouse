"""Land and/or load a range of ingest dates.

    python scripts/run_range.py --from 2026-01-01 --to 2026-01-31 --what both
    python scripts/run_range.py --from 2026-01-01 --to 2026-04-30 --what land --sources pos,crm,erp,inv,ecom

--what land   upload raw extracts to the lake      (stage 2)
--what load   load the lake files into Bronze      (stage 3)
--what both   do both, one date at a time
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from datetime import date, timedelta

from src.common.config import DEFAULT_SOURCES


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--from", dest="start", required=True)
    ap.add_argument("--to", dest="end", required=True)
    ap.add_argument("--what", choices=["land", "load", "both"], default="both")
    ap.add_argument("--sources", default=",".join(DEFAULT_SOURCES))
    a = ap.parse_args()

    d, end = date.fromisoformat(a.start), date.fromisoformat(a.end)
    if end < d:
        sys.exit("--to must not be before --from")
    modules = {"land": ["src.ingest.upload_raw"], "load": ["src.load.load_raw"], "both": ["src.ingest.upload_raw", "src.load.load_raw"]}[a.what]
    n = 0
    while d <= end:
        for module in modules:
            subprocess.run([sys.executable, "-m", module, "--dt", d.isoformat(), "--sources", a.sources],
                           check=True, stdout=subprocess.DEVNULL)
        n += 1
        if n % 10 == 0 or d == end:
            print(f"  ... through {d.isoformat()} ({n} days)")
        d += timedelta(days=1)
    print(f"done: {n} day(s), {a.what}")


if __name__ == "__main__":
    main()
