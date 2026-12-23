resource "aws_iam_role_policy_attachment" "deploy" {
  for_each = local.deploy_roles

  role       = aws_iam_role.pipeline[each.key].name
  policy_arn = aws_iam_policy.deploy[each.key].arn
}