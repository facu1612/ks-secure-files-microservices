module "this" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.cluster_name
  enabled_log_types  = var.enabled_log_types
  kubernetes_version = var.kubernetes_version

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  control_plane_subnet_ids = var.private_subnet_ids

  authentication_mode = "API_AND_CONFIG_MAP"

  enable_cluster_creator_admin_permissions = true

  access_entries = var.github_actions_role_arn == null ? {} : {
    github_actions = {
      principal_arn = var.github_actions_role_arn

      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs
  endpoint_public_access       = true
  endpoint_private_access      = true

  enable_irsa = true

  addons = {
    vpc-cni = {
      most_recent    = true
      before_compute = true
    }

    kube-proxy = {
      most_recent = true
    }

    coredns = {
      most_recent = true
    }

    eks-pod-identity-agent = {
      most_recent = true
    }
  }

  eks_managed_node_groups = {
    default = {
      instance_types = ["t3a.medium"]

      min_size     = var.min_size
      max_size     = var.max_size
      desired_size = var.desired_size

      ami_type      = "AL2023_x86_64_STANDARD"
      capacity_type = "ON_DEMAND"
      disk_size     = 30

      labels = {
        role = "general"
      }
    }
  }

  tags = var.tags
}
