variable "domain_name" {
  description = "Public hosted zone domain name"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}