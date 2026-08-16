variable "aws_region" {
  type        = string
  description = "AWS region where the tfstate bucket will be created"
}

variable "bucket_name" {
  type        = string
  description = "Globally unique S3 bucket name for Terraform state"
}