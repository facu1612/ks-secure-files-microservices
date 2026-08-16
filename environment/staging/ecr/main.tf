locals {
  common_tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.project_name
  }
}

module "ecr" {
  source = "../../../modules/ecr"

  repositories = var.repositories
  max_images   = var.max_images

  tags = local.common_tags
}
