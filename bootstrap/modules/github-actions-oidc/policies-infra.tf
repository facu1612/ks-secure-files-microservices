
data "aws_iam_policy_document" "infra" {
  for_each = local.infra_roles

  # ============================================================
  # Terraform State
  # ============================================================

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

  # ============================================================
  # ECR
  # ============================================================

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

  # ============================================================
  # VPC - Read Access
  # ============================================================

  statement {
    sid    = "VPCReadAccess"
    effect = "Allow"

    actions = [
      "ec2:DescribeVpcs",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeSubnets",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeRouteTables",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNatGateways",
      "ec2:DescribeAddresses",
      "ec2:DescribeAddressesAttribute",
      "ec2:DescribeNetworkAcls",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribeVpcEndpointServices",
      "ec2:DescribeAccountAttributes",
      "ec2:DescribeTags"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [data.aws_region.current.region]
    }
  }

  # ============================================================
  # VPC - Resource Management
  # ============================================================

  statement {
    sid    = "VPCManagement"
    effect = "Allow"

    actions = [
      # VPC
      "ec2:CreateVpc",
      "ec2:DeleteVpc",
      "ec2:ModifyVpcAttribute",

      # Subnets
      "ec2:CreateSubnet",
      "ec2:DeleteSubnet",
      "ec2:ModifySubnetAttribute",

      # Route Tables
      "ec2:CreateRouteTable",
      "ec2:DeleteRouteTable",
      "ec2:AssociateRouteTable",
      "ec2:DisassociateRouteTable",
      "ec2:ReplaceRouteTableAssociation",
      "ec2:CreateRoute",
      "ec2:ReplaceRoute",
      "ec2:DeleteRoute",

      # Internet Gateway
      "ec2:CreateInternetGateway",
      "ec2:DeleteInternetGateway",
      "ec2:AttachInternetGateway",
      "ec2:DetachInternetGateway",

      # NAT Gateway
      "ec2:CreateNatGateway",
      "ec2:DeleteNatGateway",

      # Elastic IP
      "ec2:AllocateAddress",
      "ec2:ReleaseAddress",

      # Default Network ACL
      "ec2:CreateNetworkAclEntry",
      "ec2:DeleteNetworkAclEntry",
      "ec2:ReplaceNetworkAclEntry",
      "ec2:ReplaceNetworkAclAssociation",

      # Default Security Group
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",

      # VPC Endpoints
      "ec2:CreateVpcEndpoint",
      "ec2:ModifyVpcEndpoint",
      "ec2:DeleteVpcEndpoints"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [data.aws_region.current.region]
    }
  }

  # ============================================================
  # VPC - Tag Management
  # ============================================================

  statement {
    sid    = "VPCTagManagement"
    effect = "Allow"

    actions = [
      "ec2:CreateTags",
      "ec2:DeleteTags"
    ]

    resources = [
      for resource_type in [
        "vpc",
        "subnet",
        "route-table",
        "internet-gateway",
        "natgateway",
        "elastic-ip",
        "network-acl",
        "security-group",
        "vpc-endpoint"
      ] :
      "arn:${data.aws_partition.current.partition}:ec2:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:${resource_type}/*"
    ]
  }
}

# ==============================================================
# IAM Managed Policy
# ==============================================================

resource "aws_iam_policy" "infra" {
  for_each = local.infra_roles

  name        = "${var.role_prefix}-${each.key}-policy"
  description = "Permissions for infrastructure provisioning"

  policy = data.aws_iam_policy_document.infra[each.key].json

  tags = var.tags
}
