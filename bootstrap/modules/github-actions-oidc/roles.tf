resource "aws_iam_role" "pipeline" {
  for_each = local.roles

  name                 = "${var.role_prefix}-${each.key}"
  assume_role_policy   = data.aws_iam_policy_document.github_trust[each.key].json
  max_session_duration = 3600

  tags = merge(var.tags, {
    Environment = each.value.environment
    Workload    = each.value.workload
  })
}
