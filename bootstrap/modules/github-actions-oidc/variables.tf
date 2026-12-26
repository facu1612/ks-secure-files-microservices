
variable "github_owner" {
  description = "GitHub user or organization login as it appears in the OIDC subject."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.github_owner))
    error_message = "Use the GitHub owner login without a URL, repository name or ID."
  }
}

variable "github_owner_id" {
  description = "Immutable numeric ID of the GitHub repository owner."
  type        = string

  validation {
    condition     = can(regex("^[1-9][0-9]*$", var.github_owner_id))
    error_message = "The GitHub owner ID must be a positive integer."
  }
}

variable "github_repository" {
  description = "GitHub repository name without the owner or numeric ID."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._-]+$", var.github_repository))
    error_message = "Use only the repository name, without the owner, URL or ID."
  }
}

variable "github_repository_id" {
  description = "Immutable numeric ID of the GitHub repository."
  type        = string

  validation {
    condition     = can(regex("^[1-9][0-9]*$", var.github_repository_id))
    error_message = "The GitHub repository ID must be a positive integer."
  }
}

variable "environments" {
  description = "Target environments used as suffixes in role and GitHub Environment names."
  type        = set(string)
  default     = ["testing", "staging"]

  validation {
    condition     = length(var.environments) > 0 && alltrue([for name in var.environments : can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", name))])
    error_message = "Provide at least one environment using lowercase letters, digits and internal hyphens."
  }
}

variable "workloads" {
  description = "Workloads used as prefixes in GitHub Environment names and as IAM role tags."
  type        = set(string)
  default     = ["infra", "deploy"]

  validation {
    condition     = length(var.workloads) > 0 && alltrue([for name in var.workloads : can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", name))])
    error_message = "Provide at least one workload using lowercase letters, digits and internal hyphens."
  }
}

variable "role_prefix" {
  description = "Prefix for IAM role names, followed by the workload and environment."
  type        = string
  default     = "github-eks"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_+=,.@-]+$", var.role_prefix))
    error_message = "The role prefix must be nonempty and contain only valid IAM role name characters."
  }
}

variable "deploy_ecr_repositories" {
  description = "ECR repositories that deployment roles can access"
  type        = set(string)

  default = [
    "auth",
    "file-manage"
  ]
}

variable "infra_state_bucket_name" {
  description = "S3 bucket used for Terraform remote state"
  type        = string
}

variable "tags" {
  description = "Common tags for the GitHub OIDC provider and all pipeline roles."
  type        = map(string)

  default = {
    ManagedBy = "Terraform"
    Project   = "eks-terraform-ci-cd"
  }
}
