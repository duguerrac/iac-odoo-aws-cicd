# Valores del ambiente prod. No contiene secretos: las claves las generan
# RDS (Secrets Manager) y Terraform (random_password).
aws_region   = "us-east-2"
project_name = "odoo-cicd"
environment  = "prod"

vpc_cidr             = "10.30.0.0/16"
public_subnet_cidrs  = ["10.30.1.0/24", "10.30.2.0/24"]
private_subnet_cidrs = ["10.30.11.0/24", "10.30.12.0/24"]
http_allowed_cidrs   = ["0.0.0.0/0"]

odoo_image   = "public.ecr.aws/docker/library/odoo:18.0"
odoo_modules = ["contacts", "crm", "sale_management", "purchase", "stock", "account"]

db_name           = "erp"
db_username       = "odoo"
db_instance_class = "db.t4g.micro"
db_engine_version = "16"

task_cpu      = 1024
task_memory   = 2048
desired_count = 1

# Para recibir alarmas por correo, agrega direcciones aqui (cada una confirma el correo de AWS SNS)
alert_emails = []
