output "pipeline_role_arns" {
  description = "IAM roles used by GitHub Actions"

  value = {
    for name, role in aws_iam_role.pipeline :
    name => role.arn
  }
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN"

  value = aws_iam_openid_connect_provider.github_actions.arn
}