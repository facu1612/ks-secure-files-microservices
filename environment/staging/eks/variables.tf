variable "aws_region" {
  type = string
}

variable "environment" {
  type = string
}

variable "project_name" {
  type    = string
  default = "eks-terraform-ci-cd"
}

variable "remote_state_bucket" {
  type = string
}

variable "remote_state_region" {
  type    = string
  default = "us-east-1"
}

variable "cluster_name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3a.medium"]
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 3
}

variable "cluster_endpoint_public_access_cidrs" {
  type = list(string)
}

variable "enabled_log_types" {
  type    = list(string)
  default = ["api", "audit", "authenticator"]
}

variable "github_actions_role_arn" {
  type        = string
  description = "Optional IAM role ARN used by GitHub Actions to deploy Kubernetes resources."
  default     = null
}
