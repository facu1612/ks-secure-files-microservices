variable "aws_region" {
  type = string
}

variable "environment" {
  type = string
}

variable "project_name" {
  type = string
}

variable "domain_name" {
  type = string
}

variable "api_domain_name" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}