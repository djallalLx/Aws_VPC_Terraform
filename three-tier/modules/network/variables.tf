variable "name" {
  description = "Préfixe de nommage."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR IPv4 du VPC (/16 à /19)."
  type        = string
  validation {
    condition     = try(can(cidrnetmask(var.vpc_cidr)) && tonumber(split("/", var.vpc_cidr)[1]) >= 16 && tonumber(split("/", var.vpc_cidr)[1]) <= 19, false)
    error_message = "Indiquer un CIDR IPv4 /16 à /19."
  }
}

variable "nat_count" {
  description = "Une NAT en dev, deux en prod."
  type        = number
  validation {
    condition     = contains([1, 2], var.nat_count)
    error_message = "Une ou deux NAT Gateways sont prises en charge."
  }
}
