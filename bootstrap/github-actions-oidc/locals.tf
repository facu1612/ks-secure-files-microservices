locals {
  github_repo = "${var.github_owner}/${var.github_repository}"

  roles = {
    for pair in setproduct(var.environments, var.workloads) :
    "${pair[1]}-${pair[0]}" => {
      environment = pair[0]
      workload    = pair[1]
    }
  }
}