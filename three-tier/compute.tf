locals {
  pools = { web = 80, api = 8000 }
  scripts = {
    web = templatefile("${path.module}/boot/web.sh.tftpl", {
      config = base64encode(replace(file("${path.module}/app/nginx.conf"), "BACKEND_HOST", aws_lb.service["api"].dns_name))
      page   = filebase64("${path.module}/app/index.html")
    })
    api = templatefile("${path.module}/boot/api.sh.tftpl", {
      code         = filebase64("${path.module}/app/api.py")
      requirements = filebase64("${path.module}/app/requirements.txt")
      region       = var.region
      host         = aws_db_instance.db.address
      secret       = aws_db_instance.db.master_user_secret[0].secret_arn
    })
  }
}
resource "aws_lb" "service" {
  for_each                   = local.pools
  name                       = "${local.name}-${each.key}"
  internal                   = each.key == "api"
  subnets                    = each.key == "api" ? local.ids.compute : local.ids.public
  security_groups            = [aws_security_group.tier[each.key == "api" ? "internal" : "edge"].id]
  drop_invalid_header_fields = true
  depends_on                 = [aws_route_table_association.net]
}
resource "aws_lb_target_group" "pool" {
  for_each             = local.pools
  port                 = each.value
  protocol             = "HTTP"
  vpc_id               = module.vpc.vpc_id
  deregistration_delay = 30
  health_check {
    path              = "/health"
    healthy_threshold = 2
    interval          = 15
  }
}
resource "aws_lb_listener" "service" {
  for_each          = local.pools
  load_balancer_arn = aws_lb.service[each.key].arn
  port              = each.key == "web" && local.tls ? 443 : 80
  protocol          = each.key == "web" && local.tls ? "HTTPS" : "HTTP"
  certificate_arn   = each.key == "web" ? var.certificate_arn : null
  ssl_policy        = each.key == "web" && local.tls ? "ELBSecurityPolicy-TLS13-1-2-2021-06" : null
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.pool[each.key].arn
  }
  lifecycle {
    precondition {
      condition     = each.key != "web" || !local.prod || local.tls
      error_message = "Le profil prod exige un certificat ACM régional."
    }
  }
}
resource "aws_launch_template" "node" {
  for_each               = local.pools
  name_prefix            = "${local.name}-${each.key}-"
  image_id               = data.aws_ssm_parameter.ami.value
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.tier[each.key].id]
  user_data              = base64gzip(local.scripts[each.key])
  iam_instance_profile {
    name = aws_iam_instance_profile.node[each.key].name
  }
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      encrypted             = true
      volume_type           = "gp3"
      volume_size           = 12
      delete_on_termination = true
    }
  }
  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${local.name}-${each.key}" }
  }
}
resource "aws_autoscaling_group" "pool" {
  for_each                  = local.pools
  name_prefix               = "${local.name}-${each.key}-"
  min_size                  = local.size
  max_size                  = local.prod ? 6 : 2
  vpc_zone_identifier       = local.ids.compute
  target_group_arns         = [aws_lb_target_group.pool[each.key].arn]
  health_check_type         = "ELB"
  health_check_grace_period = 600
  launch_template {
    id      = aws_launch_template.node[each.key].id
    version = tostring(aws_launch_template.node[each.key].latest_version)
  }
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 100
      max_healthy_percentage = 200
    }
  }
  depends_on = [aws_lb_listener.service, aws_iam_role_policy.secret, aws_iam_role_policy_attachment.ssm, aws_vpc_security_group_egress_rule.https, aws_vpc_security_group_egress_rule.link, aws_vpc_security_group_ingress_rule.link]
}
resource "aws_autoscaling_policy" "cpu" {
  for_each               = local.pools
  name                   = "cpu-${each.key}"
  autoscaling_group_name = aws_autoscaling_group.pool[each.key].name
  policy_type            = "TargetTrackingScaling"
  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 55
  }
}
resource "aws_sns_topic" "alerts" {
  name = "${local.name}-alerts"
}
resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == null ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}
resource "aws_cloudwatch_metric_alarm" "capacity" {
  for_each            = local.pools
  alarm_name          = "${local.name}-${each.key}-capacity"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HealthyHostCount"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 3
  comparison_operator = "LessThanThreshold"
  threshold           = local.size
  treat_missing_data  = "breaching"
  dimensions          = { LoadBalancer = aws_lb.service[each.key].arn_suffix, TargetGroup = aws_lb_target_group.pool[each.key].arn_suffix }
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}
output "alb_dns" {
  value = aws_lb.service["web"].dns_name
}
output "profile_name" {
  value = var.profile_name
}
