locals {
  # El entrypoint oficial de Odoo arma --db_host/--db_user/--db_password a partir de HOST, PORT, USER y PASSWORD
  db_env = [
    { name = "HOST", value = var.db_host },
    { name = "PORT", value = tostring(var.db_port) },
    { name = "USER", value = var.db_username },
  ]

  # PASSWORD sale de la clave que RDS guarda en Secrets Manager (campo "password")
  db_secret = { name = "PASSWORD", valueFrom = "${var.db_secret_arn}:password::" }

  log_options = {
    "awslogs-group"         = aws_cloudwatch_log_group.odoo.name
    "awslogs-region"        = var.region
    "awslogs-stream-prefix" = "odoo"
  }

  # Se ejecuta una vez (y otra vez si cambian modulos o imagen): instala los modulos y,
  # solo la primera vez, fija la clave de admin, el idioma y guarda adjuntos en la BD
  # (el disco de Fargate es efimero).
  init_script = <<-EOT
    set -e
    /entrypoint.sh odoo -d ${var.db_name} -i ${join(",", var.odoo_modules)} --without-demo=all --load-language=es_419 --stop-after-init
    /entrypoint.sh odoo shell -d ${var.db_name} --no-http <<'PY'
    import os
    icp = env['ir.config_parameter'].sudo()
    if not icp.get_param('iac.bootstrapped'):
        admin = env.ref('base.user_admin')
        admin.password = os.environ['ADMIN_PASSWORD']
        admin.lang = 'es_419'
        icp.set_param('ir_attachment.location', 'db')
        icp.set_param('iac.bootstrapped', '1')
    env.cr.commit()
    PY
  EOT
}

resource "aws_cloudwatch_log_group" "odoo" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = var.log_retention_days
}

# Clave del usuario admin de Odoo: la genera Terraform y se consulta en Secrets Manager
resource "random_password" "admin" {
  length  = 16
  special = false
}

resource "aws_secretsmanager_secret" "admin" {
  name                    = "${var.project_name}/odoo-admin-password"
  description             = "Clave del usuario admin del ERP Odoo"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "admin" {
  secret_id     = aws_secretsmanager_secret.admin.id
  secret_string = random_password.admin.result
}

resource "aws_iam_role" "execution" {
  name = "${var.project_name}-ecs-exec"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ecs-tasks.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "execution_secrets" {
  name = "read-secrets"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = [var.db_secret_arn, aws_secretsmanager_secret.admin.arn]
      }
    ]
  })
}

resource "aws_ecs_cluster" "this" {
  name = "${var.project_name}-cluster"
}

resource "aws_ecs_task_definition" "odoo" {
  family                   = "${var.project_name}-odoo"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = aws_iam_role.execution.arn

  container_definitions = jsonencode([
    {
      name         = "odoo"
      image        = var.odoo_image
      essential    = true
      portMappings = [{ containerPort = 8069, protocol = "tcp" }]
      command      = ["odoo", "-d", var.db_name, "--db-filter=^${var.db_name}$", "--no-database-list", "--proxy-mode", "--workers=0"]
      environment  = local.db_env
      secrets      = [local.db_secret]

      logConfiguration = {
        logDriver = "awslogs"
        options   = local.log_options
      }
    }
  ])
}

# Tarea de un solo uso para inicializar la base de datos (mas CPU para acelerar la instalacion)
resource "aws_ecs_task_definition" "init" {
  family                   = "${var.project_name}-odoo-init"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 2048
  memory                   = 4096
  execution_role_arn       = aws_iam_role.execution.arn

  container_definitions = jsonencode([
    {
      name        = "odoo-init"
      image       = var.odoo_image
      essential   = true
      command     = ["bash", "-c", local.init_script]
      environment = local.db_env
      secrets = [
        local.db_secret,
        { name = "ADMIN_PASSWORD", valueFrom = aws_secretsmanager_secret.admin.arn },
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options   = merge(local.log_options, { "awslogs-stream-prefix" = "init" })
      }
    }
  ])

  depends_on = [aws_secretsmanager_secret_version.admin]
}

# Corre la tarea de inicializacion y espera a que termine bien. Se vuelve a ejecutar si cambia
# la definicion (imagen o modulos) o si RDS se recrea.
resource "terraform_data" "odoo_init" {
  triggers_replace = [aws_ecs_task_definition.init.arn, var.db_host]

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = <<-EOT
      set -euo pipefail
      TASK=$(aws ecs run-task --region ${var.region} --cluster ${aws_ecs_cluster.this.name} \
        --launch-type FARGATE --task-definition ${aws_ecs_task_definition.init.arn} \
        --network-configuration "awsvpcConfiguration={subnets=[${join(",", var.public_subnet_ids)}],securityGroups=[${var.task_sg_id}],assignPublicIp=ENABLED}" \
        --query 'tasks[0].taskArn' --output text)
      echo "Tarea de inicializacion: $TASK"
      for i in $(seq 1 160); do
        STATUS=$(aws ecs describe-tasks --region ${var.region} --cluster ${aws_ecs_cluster.this.name} --tasks "$TASK" --query 'tasks[0].lastStatus' --output text)
        if [ "$STATUS" = "STOPPED" ]; then break; fi
        sleep 15
      done
      CODE=$(aws ecs describe-tasks --region ${var.region} --cluster ${aws_ecs_cluster.this.name} --tasks "$TASK" --query 'tasks[0].containers[0].exitCode' --output text)
      if [ "$CODE" != "0" ]; then
        echo "La inicializacion de Odoo fallo (exitCode=$CODE). Revisa el log group ${aws_cloudwatch_log_group.odoo.name}, prefijo init." >&2
        exit 1
      fi
      echo "Inicializacion de Odoo completada"
    EOT
  }
}

resource "aws_lb" "this" {
  name                       = "${var.project_name}-alb"
  load_balancer_type         = "application"
  internal                   = false
  security_groups            = [var.alb_sg_id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true
}

resource "aws_lb_target_group" "odoo" {
  name                 = "${var.project_name}-tg"
  port                 = 8069
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = "ip"
  deregistration_delay = 30

  health_check {
    path                = "/web/login"
    matcher             = "200"
    interval            = 30
    timeout             = 10
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.odoo.arn
  }
}

resource "aws_ecs_service" "odoo" {
  name            = "${var.project_name}-service"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.odoo.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  health_check_grace_period_seconds  = 180
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  wait_for_steady_state              = true

  # Si la nueva version no queda sana, ECS vuelve solo a la anterior
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.public_subnet_ids
    security_groups  = [var.task_sg_id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.odoo.arn
    container_name   = "odoo"
    container_port   = 8069
  }

  depends_on = [aws_lb_listener.http, terraform_data.odoo_init]
}
