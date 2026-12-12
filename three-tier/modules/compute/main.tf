data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  pools = { web = 80, api = 8000 }
  scripts = {
    web = templatefile("${var.boot_dir}/web.sh.tftpl", {
      config = base64encode(replace(file("${var.app_dir}/nginx.conf"), "BACKEND_HOST", aws_lb.service["api"].dns_name))
      page   = filebase64("${var.app_dir}/index.html")
    })
    api = templatefile("${var.boot_dir}/api.sh.tftpl", {
      code         = filebase64("${var.app_dir}/api.py")
      requirements = filebase64("${var.app_dir}/requirements.txt")
      region       = var.region
      host         = var.db_address
      secret       = var.db_secret_arn
    })
  }
}
resource "aws_lb" "service" {
  for_each                   = local.pools
  name                       = "${var.name}-${each.key}"
  internal                   = each.key == "api"
  subnets                    = each.key == "api" ? var.subnet_ids.compute : var.subnet_ids.public
  security_groups            = [var.security_group_ids[each.key == "api" ? "internal" : "edge"]]
  drop_invalid_header_fields = true
}
resource "aws_lb_target_group" "pool" {
  for_each             = local.pools
  port                 = each.value
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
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
  port              = each.key == "web" && (var.certificate_arn != null) ? 443 : 80
  protocol          = each.key == "web" && (var.certificate_arn != null) ? "HTTPS" : "HTTP"
  certificate_arn   = each.key == "web" ? var.certificate_arn : null
  ssl_policy        = each.key == "web" && (var.certificate_arn != null) ? "ELBSecurityPolicy-TLS13-1-2-2021-06" : null
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.pool[each.key].arn
  }
  lifecycle {
    precondition {
      condition     = each.key != "web" || !var.prod || (var.certificate_arn != null)
      error_message = "Le profil prod exige un certificat ACM régional."
    }
  }
}
resource "aws_launch_template" "node" {
  for_each               = local.pools
  name_prefix            = "${var.name}-${each.key}-"
  image_id               = data.aws_ssm_parameter.ami.value
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.security_group_ids[each.key]]
  user_data              = base64gzip(local.scripts[each.key])
  iam_instance_profile {
    name = var.instance_profiles[each.key]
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
      volume_size           = var.volume_size
      delete_on_termination = true
    }
  }
  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${var.name}-${each.key}" }
  }
}
resource "aws_autoscaling_group" "pool" {
  for_each                  = local.pools
  name_prefix               = "${var.name}-${each.key}-"
  min_size                  = var.min_capacity
  max_size                  = var.max_capacity
  vpc_zone_identifier       = var.subnet_ids.compute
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
  depends_on = [aws_lb_listener.service]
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
    target_value = var.cpu_target
  }
}
