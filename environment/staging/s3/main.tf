locals {
  common_tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.project_name
  }
}

module "uploads_bucket" {
  source = "../../../modules/s3"

  bucket_name        = var.bucket_name
  versioning_enabled = true

  tags = merge(local.common_tags, {
    Service = "upload-service"
  })
}
