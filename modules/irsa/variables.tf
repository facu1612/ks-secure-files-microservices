variable "name" {
  description = "Nombre del IRSA role"
  type        = string
}

variable "namespace" {
  description = "Namespace del service account"
  type        = string
}

variable "service_account_name" {
  description = "Nombre del service account"
  type        = string
}

variable "oidc_provider_arn" {
  type = string
}

variable "oidc_provider_url" {
  type = string
}

variable "policy_json" {
  description = "Policy IAM en JSON"
  type        = string
}

variable "tags" {
  type = map(string)
}