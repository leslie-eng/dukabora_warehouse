variable "project" {
  type        = string
  description = "Short project name used in resource names."
  default     = "dukabora"
}

variable "environment" {
  type        = string
  description = "dev or prod (stage 10)."
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "floci_endpoint" {
  type        = string
  description = "Where Floci listens."
  default     = "http://localhost:4566"
}

variable "warehouse_admin_username" {
  type    = string
  default = "lab_admin"
}

variable "warehouse_password" {
  type        = string
  sensitive   = true
  description = "Admin password. Comes from TF_VAR_warehouse_password (scripts/env.sh copies DWH_PASSWORD) -- never write it in a .tf file."
}

locals {
  lake_bucket_name   = "${var.project}-${var.environment}-lake"
  cluster_id         = "${var.project}-${var.environment}-dwh"
  common_name_prefix = "${var.project}-${var.environment}"
}
