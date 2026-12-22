output "pipeline_role_arns" {
  description = "IAM role ARNs keyed by GitHub Environment name (<workload>-<environment>)."
  value       = tomap({ for name, role in aws_iam_role.pipeline : name => role.arn })
}

output "github_oidc_provider_arn" {
  description = "ARN of the GitHub Actions OIDC provider."
  value       = aws_iam_openid_connect_provider.github_actions.arn
}
