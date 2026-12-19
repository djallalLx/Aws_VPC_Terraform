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
    condition     = module.network.subnet_count == 6 && module.network.nat_count == 1 && module.network.database_routes_isolated
    error_message = "Le profil dev exige six sous-réseaux et une NAT."
  }
  assert {
    condition     = !module.database.publicly_accessible && module.database.storage_encrypted && !module.database.multi_az && module.database.managed_password
    error_message = "La base de développement doit être privée, chiffrée et gérée par RDS."
  }
  assert {
    condition     = module.compute.internal["api"] && !module.compute.internal["web"] && module.security.client_cidr == var.client_cidr && module.security.database_port == 5432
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
    condition     = module.network.nat_count == 2 && module.network.database_routes_isolated && module.database.multi_az && module.database.deletion_protection && alltrue([for capacity in module.compute.min_capacities : capacity == 2]) && module.compute.protocols["web"] == "HTTPS"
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
  expect_failures = [var.certificate_arn]
}

run "custom_network" {
  command = plan
  variables {
    vpc_cidr     = "10.60.0.0/16"
    project_name = "demo"
  }
  assert {
    condition     = module.network.subnet_count == 6
    error_message = "Le module réseau doit accepter un CIDR personnalisé."
  }
}

run "reject_small_vpc" {
  command = plan
  variables {
    vpc_cidr = "10.60.0.0/24"
  }
  expect_failures = [var.vpc_cidr]
}
