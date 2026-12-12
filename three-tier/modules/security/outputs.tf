output "group_ids" {
  description = "IDs par couche"
  value       = { for key, sg in aws_security_group.tier : key => sg.id }
  depends_on  = [aws_vpc_security_group_ingress_rule.client, aws_vpc_security_group_ingress_rule.link, aws_vpc_security_group_egress_rule.link, aws_vpc_security_group_egress_rule.https]
}

output "client_cidr" {
  description = "CIDR autorisé"
  value       = aws_vpc_security_group_ingress_rule.client.cidr_ipv4
}

output "database_port" {
  description = "Port PostgreSQL"
  value       = aws_vpc_security_group_ingress_rule.link["db"].from_port
}
