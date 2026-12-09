"""Print ``export DWH_HOST=... DWH_PORT=...`` for the warehouse cluster (use with eval).

Floci's Redshift runs a real PostgreSQL container behind a proxy and assigns the host port dynamically
(range 7100-7199), so the port is read from DescribeClusters rather than assumed to be 5439.
If DWH_HOST and DWH_PORT are already set they win (useful for a plain local PostgreSQL).
"""
from __future__ import annotations

import os
import sys

from src.common.config import aws_client, env


def main() -> None:
    host, port = os.environ.get("DWH_HOST"), os.environ.get("DWH_PORT")
    if not (host and port):
        cluster_id = env("WAREHOUSE_CLUSTER_ID", f"{env('PROJECT', 'dukabora')}-{env('ENVIRONMENT', 'dev')}-dwh")
        try:
            clusters = aws_client("redshift").describe_clusters(ClusterIdentifier=cluster_id)["Clusters"]
        except Exception as err:  # noqa: BLE001 -- we want one friendly message for every failure mode
            sys.exit(f"Cannot find Redshift cluster {cluster_id!r} in Floci ({err.__class__.__name__}). "
                     "Finish stage 3 (terraform apply) or see docs/troubleshooting.md")
        endpoint = clusters[0].get("Endpoint") or {}
        host, port = endpoint.get("Address"), endpoint.get("Port")
        if not (host and port):
            sys.exit(f"Cluster {cluster_id} has no endpoint yet (status: {clusters[0].get('ClusterStatus')}). Wait a moment and retry.")
    print(f"export DWH_HOST={host}; export DWH_PORT={port}")


if __name__ == "__main__":
    main()
