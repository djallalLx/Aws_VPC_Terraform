data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  zones = slice(data.aws_availability_zones.available.names, 0, 2)
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.21.0"

  name = var.name
  cidr = var.vpc_cidr
  azs  = local.zones

  public_subnets   = [for z in range(2) : cidrsubnet(var.vpc_cidr, 8, z)]
  private_subnets  = [for z in range(2) : cidrsubnet(var.vpc_cidr, 8, 10 + z)]
  database_subnets = [for z in range(2) : cidrsubnet(var.vpc_cidr, 8, 20 + z)]

  enable_nat_gateway                 = true
  single_nat_gateway                 = var.nat_count == 1
  create_database_subnet_group       = false
  create_database_subnet_route_table = true
  create_database_nat_gateway_route  = false
  manage_default_network_acl         = false
  manage_default_route_table         = false
  manage_default_security_group      = false
}
