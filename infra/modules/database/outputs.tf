output "address" {
  description = "Host de la instancia"
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Puerto de la instancia"
  value       = aws_db_instance.this.port
}

output "identifier" {
  description = "Identificador de la instancia (dimension de CloudWatch)"
  value       = aws_db_instance.this.identifier
}

output "master_secret_arn" {
  description = "ARN del secreto con la clave maestra generado por RDS"
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}
