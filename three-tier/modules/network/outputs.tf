output "vpc_id" {
  description = "ID du VPC."
  value       = module.vpc.vpc_id
}

output "subnet_ids" {
  description = "Sous-réseaux par couche."
  value = {
    public  = module.vpc.public_subnets
    compute = module.vpc.private_subnets
    data    = module.vpc.database_subnets
  }
}

output "subnet_count" {
  description = "Nombre de sous-réseaux."
  value       = length(module.vpc.public_subnets) + length(module.vpc.private_subnets) + length(module.vpc.database_subnets)
}

output "nat_count" {
  description = "Nombre de NAT."
  value       = length(module.vpc.natgw_ids)
}

output "database_routes_isolated" {
  description = "Les tables de routage de la base sont dédiées et sans route Internet ou NAT."
  value       = length(module.vpc.database_route_table_ids) > 0 && length(module.vpc.database_nat_gateway_route_ids) == 0 && module.vpc.database_internet_gateway_route_id == null && module.vpc.database_ipv6_egress_route_id == null
}
