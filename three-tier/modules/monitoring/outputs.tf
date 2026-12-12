output "topic_arn" {
  description = "ARN du topic SNS"
  value       = aws_sns_topic.alerts.arn
}
