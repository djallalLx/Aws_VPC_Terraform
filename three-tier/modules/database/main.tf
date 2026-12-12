resource "aws_db_subnet_group" "db" {
  subnet_ids = var.subnet_ids
}
resource "aws_db_instance" "db" {
  identifier                  = var.name
  engine                      = "postgres"
  engine_version              = var.engine_version
  instance_class              = var.instance_class
  allocated_storage           = var.allocated_storage
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "stock"
  username                    = "atelier_admin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.db.name
  vpc_security_group_ids      = [var.security_group_id]
  publicly_accessible         = false
  multi_az                    = var.prod
  backup_retention_period     = var.prod ? 7 : 1
  deletion_protection         = var.prod
  skip_final_snapshot         = !var.prod
  final_snapshot_identifier   = var.prod ? "${var.name}-final" : null
}
