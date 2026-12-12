module "network" {
  source    = "./modules/network"
  name      = local.name
  vpc_cidr  = var.vpc_cidr
  nat_count = local.nat_count
}

module "security" {
  source      = "./modules/security"
  name        = local.name
  vpc_id      = module.network.vpc_id
  client_cidr = var.client_cidr
  tls         = local.tls
}

module "database" {
  source            = "./modules/database"
  name              = local.name
  prod              = local.prod
  subnet_ids        = module.network.subnet_ids.data
  security_group_id = module.security.group_ids["db"]
  engine_version    = var.db_engine_version
  instance_class    = coalesce(var.db_instance_class, local.prod ? "db.t4g.small" : "db.t4g.micro")
  allocated_storage = var.db_allocated_storage
}

module "iam" {
  source        = "./modules/iam"
  name          = local.name
  db_secret_arn = module.database.secret_arn
}

module "compute" {
  source             = "./modules/compute"
  name               = local.name
  prod               = local.prod
  region             = var.region
  vpc_id             = module.network.vpc_id
  subnet_ids         = module.network.subnet_ids
  security_group_ids = module.security.group_ids
  instance_profiles  = module.iam.instance_profiles
  certificate_arn    = var.certificate_arn
  db_address         = module.database.address
  db_secret_arn      = module.database.secret_arn
  app_dir            = "${path.module}/app"
  boot_dir           = "${path.module}/boot"
  instance_type      = var.instance_type
  volume_size        = var.instance_volume_size
  min_capacity       = local.min_capacity
  max_capacity       = local.max_capacity
  cpu_target         = var.cpu_target
}

module "monitoring" {
  source          = "./modules/monitoring"
  name            = local.name
  alarm_email     = var.alarm_email
  min_capacity    = local.min_capacity
  lb_suffixes     = module.compute.lb_suffixes
  target_suffixes = module.compute.target_suffixes
}
