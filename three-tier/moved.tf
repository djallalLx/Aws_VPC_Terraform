# Migration des anciennes adresses Terraform. Toujours vérifier le plan.

moved {
  from = module.vpc.aws_vpc.main
  to   = module.network.aws_vpc.main
}

moved {
  from = aws_subnet.net
  to   = module.network.aws_subnet.net
}

moved {
  from = aws_internet_gateway.igw
  to   = module.network.aws_internet_gateway.igw
}

moved {
  from = aws_eip.nat
  to   = module.network.aws_eip.nat
}

moved {
  from = aws_nat_gateway.out
  to   = module.network.aws_nat_gateway.out
}

moved {
  from = aws_route_table.public
  to   = module.network.aws_route_table.public
}

moved {
  from = aws_route_table.compute
  to   = module.network.aws_route_table.compute
}

moved {
  from = aws_route_table.data
  to   = module.network.aws_route_table.data
}

moved {
  from = aws_route_table_association.net
  to   = module.network.aws_route_table_association.net
}

moved {
  from = aws_security_group.tier
  to   = module.security.aws_security_group.tier
}

moved {
  from = aws_vpc_security_group_ingress_rule.client
  to   = module.security.aws_vpc_security_group_ingress_rule.client
}

moved {
  from = aws_vpc_security_group_ingress_rule.link
  to   = module.security.aws_vpc_security_group_ingress_rule.link
}

moved {
  from = aws_vpc_security_group_egress_rule.link
  to   = module.security.aws_vpc_security_group_egress_rule.link
}

moved {
  from = aws_vpc_security_group_egress_rule.https
  to   = module.security.aws_vpc_security_group_egress_rule.https
}

moved {
  from = aws_db_subnet_group.db
  to   = module.database.aws_db_subnet_group.db
}

moved {
  from = aws_db_instance.db
  to   = module.database.aws_db_instance.db
}

moved {
  from = aws_iam_role.node
  to   = module.iam.aws_iam_role.node
}

moved {
  from = aws_iam_role_policy_attachment.ssm
  to   = module.iam.aws_iam_role_policy_attachment.ssm
}

moved {
  from = aws_iam_role_policy.secret
  to   = module.iam.aws_iam_role_policy.secret
}

moved {
  from = aws_iam_instance_profile.node
  to   = module.iam.aws_iam_instance_profile.node
}

moved {
  from = aws_lb.service
  to   = module.compute.aws_lb.service
}

moved {
  from = aws_lb_target_group.pool
  to   = module.compute.aws_lb_target_group.pool
}

moved {
  from = aws_lb_listener.service
  to   = module.compute.aws_lb_listener.service
}

moved {
  from = aws_launch_template.node
  to   = module.compute.aws_launch_template.node
}

moved {
  from = aws_autoscaling_group.pool
  to   = module.compute.aws_autoscaling_group.pool
}

moved {
  from = aws_autoscaling_policy.cpu
  to   = module.compute.aws_autoscaling_policy.cpu
}

moved {
  from = aws_sns_topic.alerts
  to   = module.monitoring.aws_sns_topic.alerts
}

moved {
  from = aws_sns_topic_subscription.email
  to   = module.monitoring.aws_sns_topic_subscription.email
}

moved {
  from = aws_cloudwatch_metric_alarm.capacity
  to   = module.monitoring.aws_cloudwatch_metric_alarm.capacity
}
