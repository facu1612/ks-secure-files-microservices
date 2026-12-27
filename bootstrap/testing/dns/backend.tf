terraform {
  backend "s3" {
    key          = "bootstrap/dns/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}