locals {
  oidc_host     = "token.actions.githubusercontent.com"
  oidc_audience = "sts.amazonaws.com"
  github_repo   = "${var.github_owner}@${var.github_owner_id}/${var.github_repository}@${var.github_repository_id}"

  roles = {
    for pair in setproduct(var.environments, var.workloads) :
    "${pair[1]}-${pair[0]}" => {
      environment = pair[0]
      workload    = pair[1]
    }
  }

  deploy_roles = {
    for key, role in local.roles :
    key => role
    if role.workload == "deploy"
  }

  infra_roles = {
    for key, role in local.roles :
    key => role
    if role.workload == "infra"
  }

}
