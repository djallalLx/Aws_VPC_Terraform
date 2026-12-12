output "address" {
  description = "DNS PostgreSQL"
  value       = aws_db_instance.db.address
}

output "secret_arn" {
  description = "ARN du secret RDS, sans valeur du mot de passe"
  value       = aws_db_instance.db.master_user_secret[0].secret_arn
}

output "publicly_accessible" {
  description = "Accès public"
  value       = aws_db_instance.db.publicly_accessible
}

output "storage_encrypted" {
  description = "Chiffrement"
  value       = aws_db_instance.db.storage_encrypted
}

output "multi_az" {
  description = "Multi-AZ"
  value       = aws_db_instance.db.multi_az
}

output "deletion_protection" {
  description = "Protection suppression"
  value       = aws_db_instance.db.deletion_protection
}

output "managed_password" {
  description = "Mot de passe géré par AWS"
  value       = aws_db_instance.db.manage_master_user_password
}
