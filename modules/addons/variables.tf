variable "cluster_name" {
  type = string
}

variable "oidc_provider_arn" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "region" {
  type = string
}

variable "domain_name" {
  type = string
}

variable "external_dns_hosted_zone_arns" {
  type = list(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
