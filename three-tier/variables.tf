variable "region" {
  description = "Région AWS."
  type        = string
  default     = "eu-west-3"
}

variable "profile_name" {
  description = "Profil de déploiement dev ou prod."
  type        = string
  default     = "dev"
  validation {
    condition     = contains(["dev", "prod"], var.profile_name)
    error_message = "Choisir dev ou prod."
  }
}

variable "project_name" {
  description = "Préfixe unique du projet dans le compte et la région."
  type        = string
  default     = "stock"
  validation {
    condition     = can(regex("^[a-z]([a-z0-9-]{0,17}[a-z0-9])?$", var.project_name)) && !strcontains(var.project_name, "--")
    error_message = "Utiliser 1 à 19 caractères minuscules, chiffres ou tirets simples; début lettre, fin alphanumérique."
  }
}

variable "client_cidr" {
  description = "Réseau IPv4 autorisé à accéder au tableau."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.client_cidr)) && !endswith(var.client_cidr, "/0")
    error_message = "Indiquer un réseau IPv4 restreint, par exemple votre IP/32."
  }
}

variable "vpc_cidr" {
  description = "CIDR IPv4 du VPC, masque /16 à /19."
  type        = string
  default     = "10.42.0.0/16"
  validation {
    condition     = try(can(cidrnetmask(var.vpc_cidr)) && tonumber(split("/", var.vpc_cidr)[1]) >= 16 && tonumber(split("/", var.vpc_cidr)[1]) <= 19, false)
    error_message = "Indiquer un CIDR IPv4 /16 à /19 afin de garder des sous-réseaux ALB d'au moins /27."
  }
}

variable "certificate_arn" {
  description = "ARN du certificat ACM régional, obligatoire en prod."
  type        = string
  default     = null
  validation {
    condition     = var.profile_name != "prod" || var.certificate_arn != null
    error_message = "Le profil prod exige un certificat ACM régional."
  }
  validation {
    condition     = var.certificate_arn == null ? true : can(regex("^arn:[^:]+:acm:${var.region}:[0-9]{12}:certificate/.+$", var.certificate_arn))
    error_message = "Le certificat doit être un ARN ACM dans la région choisie."
  }
}

variable "alarm_email" {
  description = "Adresse email optionnelle pour les alertes SNS."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Type EC2 x86_64 compatible Amazon Linux 2023."
  type        = string
  default     = "t3.micro"
}

variable "instance_volume_size" {
  description = "Taille du volume EBS en Gio."
  type        = number
  default     = 12
  validation {
    condition     = var.instance_volume_size >= 12 && floor(var.instance_volume_size) == var.instance_volume_size
    error_message = "Le volume EBS doit être un entier de 12 Gio minimum."
  }
}

variable "db_instance_class" {
  description = "Classe RDS, null pour la valeur du profil."
  type        = string
  default     = null
}

variable "db_engine_version" {
  description = "Version PostgreSQL compatible avec RDS."
  type        = string
  default     = "16"
}

variable "db_allocated_storage" {
  description = "Stockage RDS gp3 en Gio."
  type        = number
  default     = 20
  validation {
    condition     = var.db_allocated_storage >= 20 && floor(var.db_allocated_storage) == var.db_allocated_storage
    error_message = "Le stockage RDS doit être un entier de 20 Gio minimum."
  }
}

variable "cpu_target" {
  description = "Cible CPU Auto Scaling en pourcentage."
  type        = number
  default     = 55
  validation {
    condition     = var.cpu_target > 0 && var.cpu_target <= 100
    error_message = "La cible CPU doit être comprise entre 0 exclu et 100 inclus."
  }
}

variable "extra_tags" {
  description = "Tags supplémentaires des ressources AWS."
  type        = map(string)
  default     = {}
}
