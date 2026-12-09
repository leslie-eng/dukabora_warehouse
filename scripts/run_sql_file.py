"""Run a .sql file against the warehouse:  python scripts/run_sql_file.py warehouse/governance.sql"""
from __future__ import annotations

import sys

from src.common.config import warehouse_connect


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("usage: python scripts/run_sql_file.py <file.sql>")
    sql = open(sys.argv[1], encoding="utf-8").read()
    if not sql.strip() or all(line.strip().startswith("--") or not line.strip() for line in sql.splitlines()):
        sys.exit(f"{sys.argv[1]} has no SQL yet -- that is your job in this stage.")
    with warehouse_connect() as conn:
        conn.execute(sql)  # one transaction: all of it or none of it
        conn.commit()
    print(f"ran {sys.argv[1]}")


if __name__ == "__main__":
    main()
