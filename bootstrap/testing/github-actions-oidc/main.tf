module "github_actions_oidc" {
  source = "../../modules/github-actions-oidc"

  github_owner         = var.github_owner
  github_owner_id      = var.github_owner_id
  github_repository    = var.github_repository
  github_repository_id = var.github_repository_id

  infra_state_bucket_name = var.infra_state_bucket_name

  environments = ["testing"]
  workloads    = ["infra", "deploy"]
  role_prefix  = "github-eks"
}