mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-3a", "eu-west-3b"] }
  }
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
}
variables {
  client_cidr = "192.0.2.10/32"
}
run "dev" {
  command = plan
  assert {
    condition     = length(aws_subnet.net) == 6 && length(aws_nat_gateway.out) == 1
    error_message = "Le profil dev exige six sous-réseaux et une NAT."
  }
  assert {
    condition     = !aws_db_instance.db.publicly_accessible && aws_db_instance.db.storage_encrypted && !aws_db_instance.db.multi_az && aws_db_instance.db.manage_master_user_password
    error_message = "La base de développement doit être privée, chiffrée et gérée par RDS."
  }
  assert {
    condition     = aws_lb.service["api"].internal && !aws_lb.service["web"].internal && aws_vpc_security_group_ingress_rule.client.cidr_ipv4 == var.client_cidr && aws_vpc_security_group_ingress_rule.link["db"].from_port == 5432
    error_message = "Vérifier les points d’entrée."
  }
}
run "prod" {
  command = plan
  variables {
    profile_name    = "prod"
    certificate_arn = "arn:aws:acm:eu-west-3:123456789012:certificate/12345678-1234-1234-1234-123456789012"
  }
  assert {
    condition     = length(aws_nat_gateway.out) == 2 && aws_db_instance.db.multi_az && aws_db_instance.db.deletion_protection && alltrue([for pool in aws_autoscaling_group.pool : pool.min_size == 2]) && aws_lb_listener.service["web"].protocol == "HTTPS"
    error_message = "Vérifier la redondance et TLS."
  }
}
run "reject_public_access" {
  command = plan
  variables {
    client_cidr = "0.0.0.0/0"
  }
  expect_failures = [var.client_cidr]
}
run "reject_plaintext_prod" {
  command = plan
  variables {
    profile_name = "prod"
  }
  expect_failures = [aws_lb_listener.service]
}
