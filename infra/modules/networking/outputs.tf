output "vpc_id" {
  description = "ID de la VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs de las subredes publicas"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs de las subredes privadas"
  value       = aws_subnet.private[*].id
}

output "alb_sg_id" {
  description = "Security group del ALB"
  value       = aws_security_group.alb.id
}

output "task_sg_id" {
  description = "Security group de las tareas de ECS"
  value       = aws_security_group.task.id
}

output "rds_sg_id" {
  description = "Security group de RDS"
  value       = aws_security_group.rds.id
}
