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