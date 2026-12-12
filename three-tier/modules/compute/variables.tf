variable "name" {
  description = "Préfixe de nommage"
  type        = string
}

variable "prod" {
  description = "Protections et redondance de production"
  type        = bool
}

variable "region" {
  description = "Région AWS"
  type        = string
}

variable "vpc_id" {
  description = "ID VPC"
  type        = string
}

variable "subnet_ids" {
  description = "Sous-réseaux des ALB et EC2"
  type        = object({ public = list(string), compute = list(string) })
}

variable "security_group_ids" {
  description = "Groupes de sécurité par couche"
  type        = map(string)
}

variable "instance_profiles" {
  description = "Profils IAM par couche"
  type        = map(string)
}

variable "certificate_arn" {
  description = "ARN ACM ou null pour HTTP en DEV"
  type        = string
}

variable "db_address" {
  description = "DNS de PostgreSQL"
  type        = string
}

variable "db_secret_arn" {
  description = "ARN du secret RDS"
  type        = string
}

variable "app_dir" {
  description = "Chemin des sources applicatives"
  type        = string
}

variable "boot_dir" {
  description = "Chemin des scripts de bootstrap"
  type        = string
}

variable "instance_type" {
  description = "Type EC2 x86_64 compatible AL2023"
  type        = string
}

variable "volume_size" {
  description = "Volume EBS en Gio"
  type        = number
}

variable "min_capacity" {
  description = "Capacité minimale par couche"
  type        = number
}

variable "max_capacity" {
  description = "Capacité maximale par couche"
  type        = number
}

variable "cpu_target" {
  description = "Cible CPU Auto Scaling"
  type        = number
}
