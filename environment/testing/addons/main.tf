locals {
  common_tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.project_name
  }
}

data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket = var.remote_state_bucket
    key    = "${var.environment}/eks/terraform.tfstate"
    region = var.remote_state_region
  }
}

data "terraform_remote_state" "dns" {
  backend = "s3"

  config = {
    bucket = var.remote_state_bucket
    key    = "${var.environment}/dns/terraform.tfstate"
    region = var.remote_state_region
  }
}

data "aws_eks_cluster" "this" {
  name = data.terraform_remote_state.eks.outputs.cluster_name
}

data "terraform_remote_state" "vpc" {
  backend = "s3"

  config = {
    bucket = var.remote_state_bucket
    key    = "${var.environment}/vpc/terraform.tfstate"
    region = var.remote_state_region
  }
}

module "addons" {
  source = "../../../modules/addons"

  cluster_name      = data.terraform_remote_state.eks.outputs.cluster_name
  oidc_provider_arn = data.terraform_remote_state.eks.outputs.oidc_provider_arn
  vpc_id            = data.terraform_remote_state.vpc.outputs.vpc_id
  region            = var.aws_region
  domain_name       = var.domain_name

  external_dns_hosted_zone_arns = [
    "arn:aws:route53:::hostedzone/${data.terraform_remote_state.dns.outputs.hosted_zone_id}"
  ]

  tags = local.common_tags
}
