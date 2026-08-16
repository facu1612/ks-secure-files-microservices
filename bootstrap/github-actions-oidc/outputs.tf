output "github_actions_role_arn" {
  description = "IAM role ARN to store in the GitHub AWS_ROLE_TO_ASSUME secret."
  value       = aws_iam_role.github_actions.arn
}

output "github_actions_role_name" {
  description = "IAM role name assumed by GitHub Actions."
  value       = aws_iam_role.github_actions.name
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN."
  value       = aws_iam_openid_connect_provider.github_actions.arn
}

output "allowed_subjects" {
  description = "GitHub OIDC subjects allowed to assume the role."
  value       = local.allowed_subjects
}
