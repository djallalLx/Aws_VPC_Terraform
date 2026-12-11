terraform {
  required_version = ">= 1.9, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.100"
    }
  }
}

variable "region" {
  default = "eu-west-3"
}
variable "profile_name" {
  default = "dev"
  validation {
    condition     = contains(["dev", "prod"], var.profile_name)
    error_message = "Choisir dev ou prod."
  }
}
variable "client_cidr" {
  type        = string
  description = "Réseau IPv4 autorisé à accéder au tableau."
  validation {
    condition     = can(cidrnetmask(var.client_cidr)) && !endswith(var.client_cidr, "/0")
    error_message = "Indiquer un réseau IPv4 restreint, par exemple votre IP/32."
  }
}
variable "certificate_arn" {
  type     = string
  default  = null
  nullable = true
}
variable "alarm_email" {
  type    = string
  default = null
}
locals {
  prod = var.profile_name == "prod"
  name = "stock-${var.profile_name}"
  tls  = var.certificate_arn != null
  size = local.prod ? 2 : 1
}
provider "aws" {
  region = var.region
  default_tags {
    tags = { Project = "Atelier", Environment = var.profile_name, ManagedBy = "Terraform" }
  }
}
data "aws_availability_zones" "available" {
  state = "available"
}
data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
module "vpc" {
  source   = "../modules/vpc"
  vpc_cidr = "10.42.0.0/16"
  vpc_name = local.name
}
locals {
  zones = slice(data.aws_availability_zones.available.names, 0, 2)
  subnets = merge([for i, tier in ["public", "compute", "data"] : {
    for z, az in local.zones : "${tier}-${z}" => { tier = tier, az = az, index = i * 10 + z, zone = z }
  }]...)
  ids = { for tier in ["public", "compute", "data"] : tier => [for z in range(2) : aws_subnet.net["${tier}-${z}"].id] }
}
resource "aws_subnet" "net" {
  for_each          = local.subnets
  vpc_id            = module.vpc.vpc_id
  availability_zone = each.value.az
  cidr_block        = cidrsubnet("10.42.0.0/16", 8, each.value.index)
  tags              = { Name = "${local.name}-${each.key}" }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = module.vpc.vpc_id
}
resource "aws_eip" "nat" {
  count  = local.size
  domain = "vpc"
}
resource "aws_nat_gateway" "out" {
  count         = local.size
  subnet_id     = local.ids.public[count.index]
  allocation_id = aws_eip.nat[count.index].id
  depends_on    = [aws_internet_gateway.igw]
}
resource "aws_route_table" "public" {
  vpc_id = module.vpc.vpc_id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}
resource "aws_route_table" "compute" {
  count  = local.size
  vpc_id = module.vpc.vpc_id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.out[count.index].id
  }
}
resource "aws_route_table" "data" {
  vpc_id = module.vpc.vpc_id
}
resource "aws_route_table_association" "net" {
  for_each       = local.subnets
  subnet_id      = aws_subnet.net[each.key].id
  route_table_id = each.value.tier == "public" ? aws_route_table.public.id : (each.value.tier == "data" ? aws_route_table.data.id : aws_route_table.compute[each.value.zone % local.size].id)
}
