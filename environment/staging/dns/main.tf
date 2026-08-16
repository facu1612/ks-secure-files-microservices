locals {
  common_tags = merge(local.default_tags, var.tags)

  default_tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.project_name
  }
}

module "dns" {
  source = "../../../modules/dns"

  domain_name     = var.domain_name
  api_domain_name = var.api_domain_name

  tags = local.common_tags
}
