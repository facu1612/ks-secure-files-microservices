variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "github_owner" {
  type = string
}

variable "github_repository" {
  type = string
}

variable "environments" {
  type    = set(string)
  default = ["testing", "staging"]
}

variable "workloads" {
  type    = set(string)
  default = ["infra", "deploy"]
}

variable "role_prefix" {
  type    = string
  default = "github-eks"
}

variable "tags" {
  type = map(string)

  default = {
    ManagedBy = "Terraform"
    Project   = "eks-terraform-ci-cd"
  }
}