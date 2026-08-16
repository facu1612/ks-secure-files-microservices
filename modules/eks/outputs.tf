output "cluster_name" {
  value = module.this.cluster_name
}

output "cluster_endpoint" {
  value = module.this.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value     = module.this.cluster_certificate_authority_data
  sensitive = true
}

output "oidc_provider_arn" {
  value = module.this.oidc_provider_arn
}

output "oidc_provider" {
  value = module.this.oidc_provider
}