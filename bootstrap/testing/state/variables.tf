variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_account_id" {
  description = "Target AWS account ID"
  type        = string
}

variable "bucket_name" {
  description = "Terraform state S3 bucket name"
  type        = string
}