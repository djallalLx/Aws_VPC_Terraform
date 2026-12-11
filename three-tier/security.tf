resource "aws_security_group" "tier" {
  for_each    = toset(["edge", "web", "internal", "api", "db"])
  name_prefix = "${local.name}-${each.key}-"
  vpc_id      = module.vpc.vpc_id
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
  from_port         = local.tls ? 443 : 80
  to_port           = local.tls ? 443 : 80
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
resource "aws_db_subnet_group" "db" {
  subnet_ids = local.ids.data
}
resource "aws_db_instance" "db" {
  identifier                  = local.name
  engine                      = "postgres"
  engine_version              = "16"
  instance_class              = local.prod ? "db.t4g.small" : "db.t4g.micro"
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "stock"
  username                    = "atelier_admin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.db.name
  vpc_security_group_ids      = [aws_security_group.tier["db"].id]
  publicly_accessible         = false
  multi_az                    = local.prod
  backup_retention_period     = local.prod ? 7 : 1
  deletion_protection         = local.prod
  skip_final_snapshot         = !local.prod
  final_snapshot_identifier   = local.prod ? "${local.name}-final" : null
}
resource "aws_iam_role" "node" {
  for_each           = toset(["web", "api"])
  name_prefix        = "${local.name}-${each.key}-"
  assume_role_policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }] })
}
resource "aws_iam_role_policy_attachment" "ssm" {
  for_each   = aws_iam_role.node
  role       = each.value.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_iam_role_policy" "secret" {
  role   = aws_iam_role.node["api"].id
  policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Action = "secretsmanager:GetSecretValue", Resource = aws_db_instance.db.master_user_secret[0].secret_arn }] })
}
resource "aws_iam_instance_profile" "node" {
  for_each = aws_iam_role.node
  role     = each.value.name
}
