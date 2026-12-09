# STAGE 3 EXERCISE -- the warehouse.   Guide: docs/stages/03-warehouse-and-bronze.md
#
# Floci emulates Amazon Redshift: creating an aws_redshift_cluster starts a real PostgreSQL container behind an
# authentication proxy.  It has no distribution keys, sort keys or columnar storage -- but SQL, schemas, roles,
# COPY-style loading and dbt all behave like a warehouse, which is what this lab practises.
#
# Create:
#   aws_redshift_cluster   cluster_identifier = local.cluster_id, node_type = "dc2.large" (any valid type),
#                          database_name = "dev"  (Floci always serves the database `dev`),
#                          master_username = var.warehouse_admin_username, master_password = var.warehouse_password,
#                          cluster_type = "single-node", skip_final_snapshot = true
#
# Questions for your design journal (README.md):
#   * Which of these arguments would you change for a real production cluster?  Why does skip_final_snapshot = true
#     make sense in a lab and not in production?
#   * The password is a variable marked sensitive.  Where does it still end up in plaintext?  (Hint: look at the state file.)
#
# If `terraform apply` cannot create the cluster against your Floci version, do NOT fight it for hours:
# docs/troubleshooting.md has plan B (create the cluster with boto3, or use the plain PostgreSQL service in compose.yaml).
# Learning to recognise "the emulator does not support this" is itself a stage-3 skill.
