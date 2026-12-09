output "lake_bucket_name" {
  description = "Name the pipeline writes raw files to."
  value       = local.lake_bucket_name
}

output "warehouse_cluster_id" {
  description = "Identifier of the (emulated) Redshift cluster created in stage 3."
  value       = local.cluster_id
}

# EXERCISE (stage 3): once your aws_redshift_cluster exists, add an output for its endpoint address and port.
# Do you need `sensitive = true` on it?  Why / why not?
