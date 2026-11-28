variable "aws_region" {
  description = "Region de AWS"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Prefijo de los recursos (debe coincidir con infra/)"
  type        = string
  default     = "odoo-cicd"
}

variable "github_owner" {
  description = "Usuario u organizacion de GitHub duena del repositorio"
  type        = string
}

variable "github_repo" {
  description = "Nombre del repositorio de GitHub"
  type        = string
  default     = "iac-odoo-aws-cicd"
}
