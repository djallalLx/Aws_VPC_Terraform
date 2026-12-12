resource "aws_sns_topic" "alerts" {
  name = "${var.name}-alerts"
}
resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == null ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}
resource "aws_cloudwatch_metric_alarm" "capacity" {
  for_each            = toset(["web", "api"])
  alarm_name          = "${var.name}-${each.key}-capacity"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HealthyHostCount"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 3
  comparison_operator = "LessThanThreshold"
  threshold           = var.min_capacity
  treat_missing_data  = "breaching"
  dimensions          = { LoadBalancer = var.lb_suffixes[each.key], TargetGroup = var.target_suffixes[each.key] }
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}
