variable "repositories" {
  type = list(string)
}

variable "image_tag_mutability" {
  type    = string
  default = "MUTABLE"
}

variable "scan_on_push" {
  type    = bool
  default = true
}

variable "max_images" {
  type    = number
  default = 10
}

variable "tags" {
  type    = map(string)
  default = {}
}