variable "aws_region" {
  description = "Region de AWS donde se crean los recursos"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Prefijo de los nombres de recursos"
  type        = string
  default     = "odoo-cicd"
}

variable "environment" {
  description = "Ambiente de despliegue"
  type        = string
  default     = "prod"
}

variable "vpc_cidr" {
  description = "Bloque CIDR de la VPC"
  type        = string
  default     = "10.30.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR de las 2 subredes publicas (ALB y tareas de Fargate)"
  type        = list(string)
  default     = ["10.30.1.0/24", "10.30.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR de las 2 subredes privadas (RDS, sin salida a Internet)"
  type        = list(string)
  default     = ["10.30.11.0/24", "10.30.12.0/24"]
}

variable "http_allowed_cidrs" {
  description = "CIDR que pueden llegar al ALB por HTTP"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "odoo_image" {
  description = "Imagen de Odoo (espejo oficial en ECR Public, sin limites de Docker Hub)"
  type        = string
  default     = "public.ecr.aws/docker/library/odoo:18.0"
}

variable "odoo_modules" {
  description = "Modulos del ERP que se instalan al inicializar la base de datos"
  type        = list(string)
  default     = ["contacts", "crm", "sale_management", "purchase", "stock", "account"]
}

variable "db_name" {
  description = "Nombre de la base de datos de la empresa"
  type        = string
  default     = "erp"
}

variable "db_username" {
  description = "Usuario maestro de PostgreSQL (la clave la genera y guarda RDS en Secrets Manager)"
  type        = string
  default     = "odoo"
}

variable "db_instance_class" {
  description = "Clase de instancia de RDS"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "Almacenamiento de RDS en GB"
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "Version mayor de PostgreSQL"
  type        = string
  default     = "16"
}

variable "db_max_connections_alarm" {
  description = "Conexiones a RDS a partir de las cuales se dispara la alarma"
  type        = number
  default     = 80
}

variable "task_cpu" {
  description = "CPU de la tarea de Odoo en unidades de Fargate (1024 = 1 vCPU)"
  type        = number
  default     = 1024
}

variable "task_memory" {
  description = "Memoria de la tarea de Odoo en MiB"
  type        = number
  default     = 2048
}

variable "desired_count" {
  description = "Numero de tareas de Odoo"
  type        = number
  default     = 1
}

variable "alert_emails" {
  description = "Correos que reciben las alarmas (cada uno debe confirmar la suscripcion)"
  type        = list(string)
  default     = []
}

variable "alarm_latency_p95_seconds" {
  description = "Umbral de latencia p95 del ALB en segundos"
  type        = number
  default     = 3
}
