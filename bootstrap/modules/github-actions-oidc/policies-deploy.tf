data "aws_iam_policy_document" "deploy" {
  for_each = local.deploy_roles

  statement {
    sid    = "ECRAuthentication"
    effect = "Allow"

    actions = [
      "ecr:GetAuthorizationToken"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "ECRImagePush"
    effect = "Allow"

    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:DescribeImages"
    ]

    resources = [
      for repository in var.deploy_ecr_repositories :
      "arn:${data.aws_partition.current.partition}:ecr:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:repository/${repository}"
    ]
  }

  statement {
    sid    = "EKSClusterAccess"
    effect = "Allow"

    actions = [
      "eks:DescribeCluster"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:eks:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:cluster/eks-${each.value.environment}"
    ]
  }
}

resource "aws_iam_policy" "deploy" {
  for_each = local.deploy_roles

  name        = "${var.role_prefix}-${each.key}-policy"
  description = "Permissions for application deployment"

  policy = data.aws_iam_policy_document.deploy[each.key].json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "infra" {
  for_each = local.infra_roles

  role       = aws_iam_role.pipeline[each.key].name
  policy_arn = aws_iam_policy.infra[each.key].arn
}