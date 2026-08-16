output "user_pool_id" {
  value = module.cognito.user_pool_id
}

output "client_id" {
  value = module.cognito.client_id
}

output "issuer_url" {
  value = module.cognito.issuer_url
}