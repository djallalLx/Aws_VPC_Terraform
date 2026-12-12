output "alb_dns" {
  description = "DNS du load balancer public. En HTTPS utiliser le domaine du certificat ACM."
  value       = module.compute.alb_dns
}

output "profile_name" {
  description = "Profil de déploiement actif."
  value       = var.profile_name
}

output "vpc_id" {
  description = "Identifiant du VPC."
  value       = module.network.vpc_id
}

output "alerts_topic_arn" {
  description = "ARN du topic SNS des alertes."
  value       = module.monitoring.topic_arn
}
