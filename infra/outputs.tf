output "erp_url" {
  description = "URL del ERP Odoo (DNS del balanceador)"
  value       = "http://${module.ecs.alb_dns_name}"
}

output "erp_login" {
  description = "Usuario administrador del ERP"
  value       = "admin"
}

output "admin_password_command" {
  description = "Comando para ver la clave del usuario admin de Odoo"
  value       = "aws secretsmanager get-secret-value --region ${var.aws_region} --secret-id ${module.ecs.admin_secret_arn} --query SecretString --output text"
}

output "dashboard_url" {
  description = "Dashboard de CloudWatch del ERP"
  value       = module.monitoring.dashboard_url
}

output "db_endpoint" {
  description = "Endpoint de RDS PostgreSQL (solo accesible desde las tareas de ECS)"
  value       = "${module.database.address}:${module.database.port}"
}

output "ecs_cluster" {
  description = "Nombre del cluster de ECS"
  value       = module.ecs.cluster_name
}

output "vpc_id" {
  description = "ID de la VPC"
  value       = module.networking.vpc_id
}
