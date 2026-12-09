"""Run a SQL statement against the warehouse and print the result as a table.

    make sql Q="select count(*) from bronze.pos_sales"
"""
from __future__ import annotations

import sys

from src.common.config import warehouse_connect


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit('usage: make sql Q="select 1"')
    with warehouse_connect() as conn, conn.cursor() as cur:
        cur.execute(sys.argv[1])
        if cur.description is None:
            print(f"OK ({cur.rowcount} rows affected)")
            conn.commit()
            return
        cols = [d.name for d in cur.description]
        rows = [["" if v is None else str(v) for v in r] for r in cur.fetchall()]
    widths = [max(len(c), *(len(r[i]) for r in rows)) if rows else len(c) for i, c in enumerate(cols)]
    line = lambda vals: " | ".join(v.ljust(w) for v, w in zip(vals, widths))
    print(line(cols))
    print("-+-".join("-" * w for w in widths))
    for r in rows:
        print(line(r))
    print(f"({len(rows)} rows)")


if __name__ == "__main__":
    main()
