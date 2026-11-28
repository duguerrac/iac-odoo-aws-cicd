variable "project_name" {
  description = "Prefijo de los nombres de recursos"
  type        = string
}

variable "region" {
  description = "Region de AWS"
  type        = string
}

variable "alert_emails" {
  description = "Correos suscritos al topico de alarmas"
  type        = list(string)
}

variable "alb_arn_suffix" {
  description = "Sufijo del ARN del ALB"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Sufijo del ARN del target group"
  type        = string
}

variable "cluster_name" {
  description = "Nombre del cluster de ECS"
  type        = string
}

variable "service_name" {
  description = "Nombre del servicio de ECS"
  type        = string
}

variable "log_group_name" {
  description = "Log group de Odoo"
  type        = string
}

variable "db_instance_id" {
  description = "Identificador de la instancia de RDS"
  type        = string
}

variable "db_max_connections_alarm" {
  description = "Umbral de conexiones de la alarma de RDS"
  type        = number
}

variable "alarm_latency_p95_seconds" {
  description = "Umbral de latencia p95 en segundos"
  type        = number
}
