output "alb_dns" {
  description = "DNS public de l'application"
  value       = aws_lb.service["web"].dns_name
}

output "lb_suffixes" {
  description = "Suffixes ARN des ALB"
  value       = { for key, lb in aws_lb.service : key => lb.arn_suffix }
}

output "target_suffixes" {
  description = "Suffixes ARN des Target Groups"
  value       = { for key, tg in aws_lb_target_group.pool : key => tg.arn_suffix }
}

output "internal" {
  description = "ALB internes"
  value       = { for key, lb in aws_lb.service : key => lb.internal }
}

output "protocols" {
  description = "Protocoles des listeners"
  value       = { for key, listener in aws_lb_listener.service : key => listener.protocol }
}

output "min_capacities" {
  description = "Capacités minimales"
  value       = { for key, pool in aws_autoscaling_group.pool : key => pool.min_size }
}
