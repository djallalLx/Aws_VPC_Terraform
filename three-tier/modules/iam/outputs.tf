output "instance_profiles" {
  description = "Noms des profils EC2 par couche"
  value       = { for key, profile in aws_iam_instance_profile.node : key => profile.name }
  depends_on  = [aws_iam_role_policy.secret, aws_iam_role_policy_attachment.ssm]
}
