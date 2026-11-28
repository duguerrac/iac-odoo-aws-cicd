variable "project_name" {
  description = "Prefijo de los nombres de recursos"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subredes privadas del grupo de subredes de RDS"
  type        = list(string)
}

variable "rds_sg_id" {
  description = "Security group de RDS"
  type        = string
}

variable "db_name" {
  description = "Nombre de la base de datos inicial"
  type        = string
}

variable "db_username" {
  description = "Usuario maestro"
  type        = string
}

variable "instance_class" {
  description = "Clase de instancia"
  type        = string
}

variable "allocated_storage" {
  description = "Almacenamiento en GB"
  type        = number
}

variable "engine_version" {
  description = "Version mayor de PostgreSQL"
  type        = string
}
