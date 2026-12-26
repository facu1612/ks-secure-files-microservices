data "tls_certificate" "github_actions" {
  url = "https://${local.oidc_host}"
}

resource "aws_iam_openid_connect_provider" "github_actions" {
  url            = data.tls_certificate.github_actions.url
  client_id_list = [local.oidc_audience]
  thumbprint_list = [
    data.tls_certificate.github_actions.certificates[0].sha1_fingerprint
  ]

  tags = var.tags
}
