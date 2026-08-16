variable "environment" {
  type    = string
  default = "staging"
}

variable "project_name" {
  type    = string
  default = "eks-terraform-ci-cd"
}

variable "repositories" {
  type = list(string)
}

variable "max_images" {
  type    = number
  default = 10
}

variable "aws_region" {
  type = string
}
