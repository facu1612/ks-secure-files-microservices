variable "aws_region" {
  type        = string
  description = "AWS region used by the provider."
  default     = "us-east-1"
}

variable "github_owner" {
  type        = string
  description = "GitHub organization or user that owns the repository."
}

variable "github_repository" {
  type        = string
  description = "GitHub repository name."
}

variable "role_name" {
  type        = string
  description = "IAM role name assumed by GitHub Actions through OIDC."
  default     = "github-actions-eks-terraform-ci-cd"
}

variable "allowed_environments" {
  type        = list(string)
  description = "GitHub Environments allowed to assume the role."
  default     = ["testing", "staging"]
}

variable "allowed_branches" {
  type        = list(string)
  description = "Git branches allowed to assume the role when no GitHub Environment is used."
  default     = ["main"]
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to IAM resources."
  default = {
    ManagedBy = "terraform"
    Project   = "eks-terraform-ci-cd"
  }
}
