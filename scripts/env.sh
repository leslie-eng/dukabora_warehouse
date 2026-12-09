#!/usr/bin/env bash
# Run a command with the project environment loaded.
#   scripts/env.sh [--warehouse] <command...>
# --warehouse also resolves DWH_HOST / DWH_PORT from Floci (the Redshift port is assigned dynamically).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [ -f .env ]; then set -a; . ./.env; set +a; fi
[ -d "$ROOT/.venv/bin" ] && export PATH="$ROOT/.venv/bin:$PATH"
export PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}"
export DBT_PROFILES_DIR="$ROOT/dbt"
export DBT_PROJECT_DIR="$ROOT/dbt"
# Terraform reads TF_VAR_*; reuse the warehouse password so it only lives in .env
export TF_VAR_warehouse_password="${TF_VAR_warehouse_password:-${DWH_PASSWORD:-}}"

if [ "${1:-}" = "--warehouse" ]; then
  shift
  if [ -z "${DWH_HOST:-}" ] || [ -z "${DWH_PORT:-}" ]; then
    out="$(python scripts/warehouse_env.py)" || exit 1
    eval "$out"
  fi
  export DWH_HOST DWH_PORT
fi
exec "$@"
