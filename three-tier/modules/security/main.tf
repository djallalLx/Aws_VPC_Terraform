resource "aws_security_group" "tier" {
  for_each    = toset(["edge", "web", "internal", "api", "db"])
  name_prefix = "${var.name}-${each.key}-"
  vpc_id      = var.vpc_id
}
locals {
  links = {
    web   = { from = "edge", to = "web", port = 80 }
    proxy = { from = "web", to = "internal", port = 80 }
    api   = { from = "internal", to = "api", port = 8000 }
    db    = { from = "api", to = "db", port = 5432 }
  }
}
resource "aws_vpc_security_group_ingress_rule" "client" {
  security_group_id = aws_security_group.tier["edge"].id
  cidr_ipv4         = var.client_cidr
  ip_protocol       = "tcp"
  from_port         = var.tls ? 443 : 80
  to_port           = var.tls ? 443 : 80
}
resource "aws_vpc_security_group_ingress_rule" "link" {
  for_each                     = local.links
  security_group_id            = aws_security_group.tier[each.value.to].id
  referenced_security_group_id = aws_security_group.tier[each.value.from].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}
resource "aws_vpc_security_group_egress_rule" "link" {
  for_each                     = local.links
  security_group_id            = aws_security_group.tier[each.value.from].id
  referenced_security_group_id = aws_security_group.tier[each.value.to].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}
resource "aws_vpc_security_group_egress_rule" "https" {
  for_each          = toset(["web", "api"])
  security_group_id = aws_security_group.tier[each.key].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
