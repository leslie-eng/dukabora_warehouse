# The AWS provider pointed at Floci.  Every endpoint override below is what makes "aws" mean "my laptop".
# Credentials are the lab placeholders from .env (AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY) -- not real ones.
provider "aws" {
  region = var.region

  # Floci does not implement the account/identity checks the provider runs by default.
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  skip_region_validation      = true

  # Path-style addressing: http://localhost:4566/<bucket>, not http://<bucket>.localhost:4566
  s3_use_path_style = true

  endpoints {
    s3       = var.floci_endpoint
    dynamodb = var.floci_endpoint
    redshift = var.floci_endpoint
    iam      = var.floci_endpoint
    sts      = var.floci_endpoint
    ec2      = var.floci_endpoint
  }

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
