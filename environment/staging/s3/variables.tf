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

variable "bucket_name" {
  type = string
}
