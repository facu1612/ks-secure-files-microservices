output "vpc_id" {
  value = module.this.vpc_id
}

output "vpc_cidr_block" {
  value = module.this.vpc_cidr_block
}

output "public_subnets" {
  value = module.this.public_subnets
}

output "private_subnets" {
  value = module.this.private_subnets
}

output "public_route_table_ids" {
  value = module.this.public_route_table_ids
}

output "private_route_table_ids" {
  value = module.this.private_route_table_ids
}

output "nat_public_ips" {
  value = module.this.nat_public_ips
}

output "s3_vpc_endpoint_id" {
  value = try(aws_vpc_endpoint.s3[0].id, null)
}

output "s3_vpc_endpoint_prefix_list_id" {
  value = try(aws_vpc_endpoint.s3[0].prefix_list_id, null)
}
