#!/usr/bin/env bash
# dbt with the project environment and the warehouse connection resolved:  scripts/dbt.sh build --select tag:stage5
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$ROOT/scripts/env.sh" --warehouse dbt "$@"
