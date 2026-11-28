output "alb_dns_name" {
  description = "DNS del balanceador"
  value       = aws_lb.this.dns_name
}

output "alb_arn_suffix" {
  description = "Sufijo del ARN del ALB (dimension de CloudWatch)"
  value       = aws_lb.this.arn_suffix
}

output "target_group_arn_suffix" {
  description = "Sufijo del ARN del target group (dimension de CloudWatch)"
  value       = aws_lb_target_group.odoo.arn_suffix
}

output "cluster_name" {
  description = "Nombre del cluster de ECS"
  value       = aws_ecs_cluster.this.name
}

output "service_name" {
  description = "Nombre del servicio de ECS"
  value       = aws_ecs_service.odoo.name
}

output "log_group_name" {
  description = "Log group de Odoo"
  value       = aws_cloudwatch_log_group.odoo.name
}

output "admin_secret_arn" {
  description = "ARN del secreto con la clave del admin de Odoo"
  value       = aws_secretsmanager_secret.admin.arn
}
