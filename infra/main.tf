provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Application = "odoo-erp"
    }
  }
}

module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  http_allowed_cidrs   = var.http_allowed_cidrs
}

module "database" {
  source = "./modules/database"

  project_name       = var.project_name
  private_subnet_ids = module.networking.private_subnet_ids
  rds_sg_id          = module.networking.rds_sg_id

  db_name           = var.db_name
  db_username       = var.db_username
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  engine_version    = var.db_engine_version
}

module "ecs" {
  source = "./modules/ecs"

  project_name      = var.project_name
  region            = var.aws_region
  vpc_id            = module.networking.vpc_id
  public_subnet_ids = module.networking.public_subnet_ids
  alb_sg_id         = module.networking.alb_sg_id
  task_sg_id        = module.networking.task_sg_id

  odoo_image    = var.odoo_image
  odoo_modules  = var.odoo_modules
  task_cpu      = var.task_cpu
  task_memory   = var.task_memory
  desired_count = var.desired_count

  db_name       = var.db_name
  db_username   = var.db_username
  db_host       = module.database.address
  db_port       = module.database.port
  db_secret_arn = module.database.master_secret_arn
}

module "monitoring" {
  source = "./modules/monitoring"

  project_name = var.project_name
  region       = var.aws_region
  alert_emails = var.alert_emails

  alb_arn_suffix          = module.ecs.alb_arn_suffix
  target_group_arn_suffix = module.ecs.target_group_arn_suffix
  cluster_name            = module.ecs.cluster_name
  service_name            = module.ecs.service_name
  log_group_name          = module.ecs.log_group_name

  db_instance_id            = module.database.identifier
  db_max_connections_alarm  = var.db_max_connections_alarm
  alarm_latency_p95_seconds = var.alarm_latency_p95_seconds
}
