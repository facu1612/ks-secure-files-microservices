data "tls_certificate" "github_actions" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_repo = "${var.github_owner}/${var.github_repository}"

  environment_subjects = [
    for environment in var.allowed_environments :
    "repo:${local.github_repo}:environment:${environment}"
  ]

  branch_subjects = [
    for branch in var.allowed_branches :
    "repo:${local.github_repo}:ref:refs/heads/${branch}"
  ]

  allowed_subjects = concat(local.environment_subjects, local.branch_subjects)
}

resource "aws_iam_openid_connect_provider" "github_actions" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com"
  ]

  thumbprint_list = [
    data.tls_certificate.github_actions.certificates[0].sha1_fingerprint
  ]

  tags = var.tags
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRoleWithWebIdentity"
    ]

    principals {
      type = "Federated"
      identifiers = [
        aws_iam_openid_connect_provider.github_actions.arn
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = local.allowed_subjects
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.assume_role.json

  tags = var.tags
}

data "aws_iam_policy_document" "github_actions" {
  statement {
    sid    = "AllowTerraformAndDeploymentForDemo"
    effect = "Allow"

    actions = [
      "acm:*",
      "autoscaling:*",
      "cloudwatch:*",
      "cognito-idp:*",
      "ec2:*",
      "ecr:*",
      "eks:*",
      "elasticloadbalancing:*",
      "iam:*",
      "logs:*",
      "route53:*",
      "s3:*",
      "sts:GetCallerIdentity"
    ]

    resources = ["*"]
  }
}

resource "aws_iam_policy" "github_actions" {
  name        = "${var.role_name}-policy"
  description = "Permissions used by GitHub Actions to deploy Terraform infrastructure and EKS APIs for this demo."
  policy      = data.aws_iam_policy_document.github_actions.json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "github_actions" {
  role       = aws_iam_role.github_actions.name
  policy_arn = aws_iam_policy.github_actions.arn
}
