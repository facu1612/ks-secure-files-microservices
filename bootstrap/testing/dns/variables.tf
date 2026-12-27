variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_account_id" {
  description = "Target AWS account ID"
  type        = string
}

variable "domain_name" {
  description = "Hosted zone domain name"
  type        = string
}

variable "environment" {
  description = "Target environment"
  type        = string

  validation {
    condition     = contains(["testing", "staging"], var.environment)
    error_message = "Environment must be testing or staging."
  }
}