variable "name" {
  description = "Préfixe de nommage"
  type        = string
}

variable "db_secret_arn" {
  description = "ARN du seul secret RDS autorisé"
  type        = string
}
