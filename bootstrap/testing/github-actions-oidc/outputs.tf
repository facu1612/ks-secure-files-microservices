output "pipeline_role_arns" {
  description = "GitHub Actions pipeline IAM role ARNs"
  value       = module.github_actions_oidc.pipeline_role_arns
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN"
  value       = module.github_actions_oidc.github_oidc_provider_arn
}