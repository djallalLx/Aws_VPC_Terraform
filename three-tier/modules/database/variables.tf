variable "name" {
  description = "Préfixe de nommage"
  type        = string
}

variable "prod" {
  description = "Protections et redondance de production"
  type        = bool
}

variable "subnet_ids" {
  description = "Sous-réseaux de la base"
  type        = list(string)
}

variable "security_group_id" {
  description = "Groupe de sécurité de RDS"
  type        = string
}

variable "engine_version" {
  description = "Version PostgreSQL"
  type        = string
}

variable "instance_class" {
  description = "Classe RDS"
  type        = string
}

variable "allocated_storage" {
  description = "Stockage gp3 en Gio"
  type        = number
}
