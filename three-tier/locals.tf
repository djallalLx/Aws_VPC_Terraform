locals {
  prod         = var.profile_name == "prod"
  name         = "${var.project_name}-${var.profile_name}"
  tls          = var.certificate_arn != null
  min_capacity = local.prod ? 2 : 1
  max_capacity = local.prod ? 6 : 2
  nat_count    = local.prod ? 2 : 1
}
