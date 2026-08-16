locals {
  common_tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.project_name
  }
}

module "cognito" {
  source = "../../../modules/cognito"

  name          = "eks-${var.environment}-userpool"
  domain_prefix = "fpesoa-${var.environment}-auth"

  tags = local.common_tags
}
