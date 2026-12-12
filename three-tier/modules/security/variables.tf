variable "name" {
  description = "Préfixe de nommage"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
}

variable "client_cidr" {
  description = "CIDR IPv4 autorisé"
  type        = string
}

variable "tls" {
  description = "HTTPS sur ALB public"
  type        = bool
}
