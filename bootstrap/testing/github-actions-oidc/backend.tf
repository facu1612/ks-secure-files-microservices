terraform {
  backend "s3" {
    key          = "bootstrap/github-actions-oidc/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}