output "vpc_id" {
  description = "ID du VPC."
  value       = aws_vpc.main.id
}

output "subnet_ids" {
  description = "Sous-réseaux par couche."
  value       = local.ids
  depends_on  = [aws_route_table_association.net]
}

output "subnet_count" {
  description = "Nombre de sous-réseaux."
  value       = length(aws_subnet.net)
}

output "nat_count" {
  description = "Nombre de NAT."
  value       = length(aws_nat_gateway.out)
}
