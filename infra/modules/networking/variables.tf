variable "project_name" {
  description = "Prefijo de los nombres de recursos"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloque CIDR de la VPC"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR de las 2 subredes publicas"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR de las 2 subredes privadas"
  type        = list(string)
}

variable "http_allowed_cidrs" {
  description = "CIDR que pueden llegar al ALB por HTTP"
  type        = list(string)
}
