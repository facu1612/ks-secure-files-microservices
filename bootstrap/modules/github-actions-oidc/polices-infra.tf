data "aws_iam_policy_document" "infra" {
  for_each = local.infra_roles

  # Terraform backend bucket access
  statement {
    sid    = "TerraformStateBucket"
    effect = "Allow"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${var.infra_state_bucket_name}"
    ]
  }

  # Terraform remote state access
  statement {
    sid    = "TerraformStateObjects"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      for component in [
        "vpc", "eks", "addons", "s3",
        "cognito", "ecr", "dns", "irsa"
      ] :
      "arn:${data.aws_partition.current.partition}:s3:::${var.infra_state_bucket_name}/${each.value.environment}/${component}/terraform.tfstate"
    ]
  }

  # ECR repository management
  statement {
    sid    = "ECRRepositoryManagement"
    effect = "Allow"

    actions = [
      "ecr:CreateRepository",
      "ecr:DeleteRepository",
      "ecr:DescribeRepositories",
      "ecr:PutImageScanningConfiguration",
      "ecr:PutImageTagMutability",
      "ecr:ListTagsForResource",
      "ecr:TagResource",
      "ecr:UntagResource",
      "ecr:PutLifecyclePolicy",
      "ecr:GetLifecyclePolicy",
      "ecr:DeleteLifecyclePolicy"
    ]

    resources = [
      for repository in var.deploy_ecr_repositories :
      "arn:${data.aws_partition.current.partition}:ecr:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:repository/${repository}"
    ]
  }
}

resource "aws_iam_policy" "infra" {
  for_each = local.infra_roles

  name        = "${var.role_prefix}-${each.key}-policy"
  description = "Permissions for infrastructure provisioning"

  policy = data.aws_iam_policy_document.infra[each.key].json

  tags = var.tags
}