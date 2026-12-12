variable "name" {
  description = "Préfixe de nommage"
  type        = string
}

variable "alarm_email" {
  description = "Email SNS optionnel, null si désactivé"
  type        = string
}

variable "min_capacity" {
  description = "Seuil de cibles saines"
  type        = number
}

variable "lb_suffixes" {
  description = "Suffixes ARN des ALB"
  type        = map(string)
}

variable "target_suffixes" {
  description = "Suffixes ARN des Target Groups"
  type        = map(string)
}
