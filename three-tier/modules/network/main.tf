data "aws_availability_zones" "available" {
  state = "available"
}
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = var.name }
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
  vpc_id            = aws_vpc.main.id
  availability_zone = each.value.az
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, each.value.index)
  tags              = { Name = "${var.name}-${each.key}" }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
}
resource "aws_eip" "nat" {
  count  = var.nat_count
  domain = "vpc"
}
resource "aws_nat_gateway" "out" {
  count         = var.nat_count
  subnet_id     = local.ids.public[count.index]
  allocation_id = aws_eip.nat[count.index].id
  depends_on    = [aws_internet_gateway.igw]
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}
resource "aws_route_table" "compute" {
  count  = var.nat_count
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.out[count.index].id
  }
}
resource "aws_route_table" "data" {
  vpc_id = aws_vpc.main.id
}
resource "aws_route_table_association" "net" {
  for_each       = local.subnets
  subnet_id      = aws_subnet.net[each.key].id
  route_table_id = each.value.tier == "public" ? aws_route_table.public.id : (each.value.tier == "data" ? aws_route_table.data.id : aws_route_table.compute[each.value.zone % var.nat_count].id)
}
