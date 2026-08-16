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

data "terraform_remote_state" "s3" {
  backend = "s3"

  config = {
    bucket = var.remote_state_bucket
    key    = "${var.environment}/s3/terraform.tfstate"
    region = var.remote_state_region
  }
}

data "aws_iam_policy_document" "s3_access" {
  statement {
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:ListBucket"
    ]

    resources = [
      "arn:aws:s3:::${data.terraform_remote_state.s3.outputs.bucket_name}",
      "arn:aws:s3:::${data.terraform_remote_state.s3.outputs.bucket_name}/*"
    ]
  }
}

module "upload_service_irsa" {
  source = "../../../modules/irsa"

  name                 = "upload-service-${var.environment}"
  namespace            = var.environment
  service_account_name = "file-manage"

  oidc_provider_arn = data.terraform_remote_state.eks.outputs.oidc_provider_arn
  oidc_provider_url = data.terraform_remote_state.eks.outputs.oidc_provider

  policy_json = data.aws_iam_policy_document.s3_access.json

  tags = merge(local.common_tags, {
    Service = "file-manage"
  })
}
