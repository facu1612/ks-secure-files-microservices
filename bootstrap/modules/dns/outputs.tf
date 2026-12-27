output "hosted_zone_id" {
  description = "Route 53 hosted zone ID"
  value       = aws_route53_zone.this.zone_id
}

output "name_servers" {
  description = "Hosted zone name servers"
  value       = aws_route53_zone.this.name_servers
}