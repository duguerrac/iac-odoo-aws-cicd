variable "project_name" {
  description = "Prefijo de los nombres de recursos"
  type        = string
}

variable "region" {
  description = "Region de AWS"
  type        = string
}

variable "vpc_id" {
  description = "ID de la VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "Subredes publicas para el ALB y las tareas"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "Security group del ALB"
  type        = string
}

variable "task_sg_id" {
  description = "Security group de las tareas"
  type        = string
}

variable "odoo_image" {
  description = "Imagen de Odoo"
  type        = string
}

variable "odoo_modules" {
  description = "Modulos de Odoo a instalar"
  type        = list(string)
}

variable "task_cpu" {
  description = "CPU de la tarea en unidades de Fargate"
  type        = number
}

variable "task_memory" {
  description = "Memoria de la tarea en MiB"
  type        = number
}

variable "desired_count" {
  description = "Numero de tareas de Odoo"
  type        = number
}

variable "db_name" {
  description = "Nombre de la base de datos de Odoo"
  type        = string
}

variable "db_username" {
  description = "Usuario de PostgreSQL"
  type        = string
}

variable "db_host" {
  description = "Host de RDS"
  type        = string
}

variable "db_port" {
  description = "Puerto de RDS"
  type        = number
}

variable "db_secret_arn" {
  description = "ARN del secreto de RDS con la clave maestra"
  type        = string
}

variable "log_retention_days" {
  description = "Dias de retencion de los logs"
  type        = number
  default     = 7
}
