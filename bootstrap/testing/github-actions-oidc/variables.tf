variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_account_id" {
  description = "Target AWS account ID"
  type        = string
}

variable "github_owner" {
  type = string
}

variable "github_owner_id" {
  type = string
}

variable "github_repository" {
  type = string
}

variable "github_repository_id" {
  type = string
}

variable "infra_state_bucket_name" {
  description = "S3 bucket used for Terraform remote state"
  type        = string
}