# STAGE 1 EXERCISE -- the data lake bucket.   Guide: docs/stages/01-terraform-foundation.md
#
# Create (names come from local.lake_bucket_name, defined in variables.tf):
#   1. aws_s3_bucket                               the bucket itself            (tags come from the provider's default_tags)
#   2. aws_s3_bucket_versioning                    Enabled -- the raw zone must survive an accidental overwrite
#   3. aws_s3_bucket_public_access_block           all four settings true -- a lake of customer data is never public
#   4. aws_s3_bucket_server_side_encryption_configuration   AES256 (does Floci accept it? what do you learn if it does not?)
#   5. (stretch) aws_s3_bucket_lifecycle_configuration      what should happen to the `quarantine/` prefix after 90 days?
#
# Then:   make tf-init && make tf-plan      (read the plan!)      make tf-apply      make check STAGE=1
#
# Keep it small.  A resource you cannot explain is a resource you cannot debug.
