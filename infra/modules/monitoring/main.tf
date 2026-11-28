locals {
  dashboard_name = "${var.project_name}-erp"

  alb = ["LoadBalancer", var.alb_arn_suffix]
  tg  = ["TargetGroup", var.target_group_arn_suffix]
  ecs = ["ClusterName", var.cluster_name, "ServiceName", var.service_name]
  rds = ["DBInstanceIdentifier", var.db_instance_id]

  # Cada alarma: metrica, umbral y como tratar los datos faltantes
  alarms = {
    "alb-5xx" = {
      description        = "El ERP devuelve errores 5xx (Odoo o el contenedor fallan)"
      namespace          = "AWS/ApplicationELB"
      metric_name        = "HTTPCode_Target_5XX_Count"
      dimensions         = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
      statistic          = "Sum"
      extended_statistic = null
      comparison         = "GreaterThanOrEqualToThreshold"
      threshold          = 5
      period             = 300
      evaluation_periods = 1
      missing            = "notBreaching"
    }
    "alb-sin-tareas-sanas" = {
      description        = "No hay ninguna tarea sana detras del balanceador: el ERP esta caido"
      namespace          = "AWS/ApplicationELB"
      metric_name        = "HealthyHostCount"
      dimensions         = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
      statistic          = "Minimum"
      extended_statistic = null
      comparison         = "LessThanThreshold"
      threshold          = 1
      period             = 60
      evaluation_periods = 3
      missing            = "breaching"
    }
    "alb-latencia-p95" = {
      description        = "La latencia p95 del ERP supera el umbral"
      namespace          = "AWS/ApplicationELB"
      metric_name        = "TargetResponseTime"
      dimensions         = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
      statistic          = null
      extended_statistic = "p95"
      comparison         = "GreaterThanThreshold"
      threshold          = var.alarm_latency_p95_seconds
      period             = 300
      evaluation_periods = 2
      missing            = "notBreaching"
    }
    "ecs-cpu" = {
      description        = "CPU del servicio de Odoo por encima del 80%"
      namespace          = "AWS/ECS"
      metric_name        = "CPUUtilization"
      dimensions         = { ClusterName = var.cluster_name, ServiceName = var.service_name }
      statistic          = "Average"
      extended_statistic = null
      comparison         = "GreaterThanThreshold"
      threshold          = 80
      period             = 300
      evaluation_periods = 2
      missing            = "notBreaching"
    }
    "ecs-memoria" = {
      description        = "Memoria del servicio de Odoo por encima del 85%"
      namespace          = "AWS/ECS"
      metric_name        = "MemoryUtilization"
      dimensions         = { ClusterName = var.cluster_name, ServiceName = var.service_name }
      statistic          = "Average"
      extended_statistic = null
      comparison         = "GreaterThanThreshold"
      threshold          = 85
      period             = 300
      evaluation_periods = 2
      missing            = "notBreaching"
    }
    "rds-cpu" = {
      description        = "CPU de RDS por encima del 80%"
      namespace          = "AWS/RDS"
      metric_name        = "CPUUtilization"
      dimensions         = { DBInstanceIdentifier = var.db_instance_id }
      statistic          = "Average"
      extended_statistic = null
      comparison         = "GreaterThanThreshold"
      threshold          = 80
      period             = 300
      evaluation_periods = 2
      missing            = "notBreaching"
    }
    "rds-conexiones" = {
      description        = "Conexiones a PostgreSQL cerca del limite de la instancia"
      namespace          = "AWS/RDS"
      metric_name        = "DatabaseConnections"
      dimensions         = { DBInstanceIdentifier = var.db_instance_id }
      statistic          = "Maximum"
      extended_statistic = null
      comparison         = "GreaterThanThreshold"
      threshold          = var.db_max_connections_alarm
      period             = 300
      evaluation_periods = 1
      missing            = "notBreaching"
    }
    "rds-almacenamiento" = {
      description        = "Quedan menos de 2 GiB libres en el disco de RDS"
      namespace          = "AWS/RDS"
      metric_name        = "FreeStorageSpace"
      dimensions         = { DBInstanceIdentifier = var.db_instance_id }
      statistic          = "Minimum"
      extended_statistic = null
      comparison         = "LessThanThreshold"
      threshold          = 2147483648
      period             = 300
      evaluation_periods = 1
      missing            = "notBreaching"
    }
  }
}

resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count = length(var.alert_emails)

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_emails[count.index]
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.alarms

  alarm_name          = "${var.project_name}-${each.key}"
  alarm_description   = each.value.description
  namespace           = each.value.namespace
  metric_name         = each.value.metric_name
  dimensions          = each.value.dimensions
  statistic           = each.value.statistic
  extended_statistic  = each.value.extended_statistic
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  period              = each.value.period
  evaluation_periods  = each.value.evaluation_periods
  treat_missing_data  = each.value.missing

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "erp" {
  dashboard_name = local.dashboard_name

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "alarm", x = 0, y = 0, width = 24, height = 3
        properties = {
          title  = "Estado de las alarmas"
          alarms = [for a in aws_cloudwatch_metric_alarm.this : a.arn]
        }
      },
      {
        type = "metric", x = 0, y = 3, width = 8, height = 6
        properties = {
          title  = "ALB: peticiones y errores 5xx"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/ApplicationELB", "RequestCount"], local.alb, [{ stat = "Sum", label = "Peticiones" }]),
            concat(["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count"], local.alb, [{ stat = "Sum", label = "5xx" }]),
            concat(["AWS/ApplicationELB", "HTTPCode_Target_4XX_Count"], local.alb, [{ stat = "Sum", label = "4xx" }]),
          ]
        }
      },
      {
        type = "metric", x = 8, y = 3, width = 8, height = 6
        properties = {
          title  = "ALB: latencia de respuesta (s)"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/ApplicationELB", "TargetResponseTime"], local.alb, [{ stat = "p50", label = "p50" }]),
            concat(["AWS/ApplicationELB", "TargetResponseTime"], local.alb, [{ stat = "p95", label = "p95" }]),
            concat(["AWS/ApplicationELB", "TargetResponseTime"], local.alb, [{ stat = "p99", label = "p99" }]),
          ]
        }
      },
      {
        type = "metric", x = 16, y = 3, width = 8, height = 6
        properties = {
          title  = "ALB: tareas sanas y no sanas"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            concat(["AWS/ApplicationELB", "HealthyHostCount"], local.tg, local.alb, [{ stat = "Minimum", label = "Sanas" }]),
            concat(["AWS/ApplicationELB", "UnHealthyHostCount"], local.tg, local.alb, [{ stat = "Maximum", label = "No sanas" }]),
          ]
        }
      },
      {
        type = "metric", x = 0, y = 9, width = 8, height = 6
        properties = {
          title  = "ECS: CPU y memoria (%)"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/ECS", "CPUUtilization"], local.ecs, [{ stat = "Average", label = "CPU" }]),
            concat(["AWS/ECS", "MemoryUtilization"], local.ecs, [{ stat = "Average", label = "Memoria" }]),
          ]
        }
      },
      {
        type = "metric", x = 8, y = 9, width = 8, height = 6
        properties = {
          title  = "RDS: CPU (%)"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/RDS", "CPUUtilization"], local.rds, [{ stat = "Average", label = "CPU" }]),
          ]
        }
      },
      {
        type = "metric", x = 16, y = 9, width = 8, height = 6
        properties = {
          title  = "RDS: conexiones"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/RDS", "DatabaseConnections"], local.rds, [{ stat = "Maximum", label = "Conexiones" }]),
          ]
        }
      },
      {
        type = "metric", x = 0, y = 15, width = 12, height = 6
        properties = {
          title  = "RDS: almacenamiento libre (bytes)"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/RDS", "FreeStorageSpace"], local.rds, [{ stat = "Minimum", label = "Libre" }]),
          ]
        }
      },
      {
        type = "metric", x = 12, y = 15, width = 12, height = 6
        properties = {
          title  = "RDS: memoria disponible (bytes)"
          view   = "timeSeries"
          region = var.region
          period = 300
          metrics = [
            concat(["AWS/RDS", "FreeableMemory"], local.rds, [{ stat = "Minimum", label = "Disponible" }]),
          ]
        }
      },
      {
        type = "log", x = 0, y = 21, width = 24, height = 6
        properties = {
          title  = "Logs de Odoo: errores recientes"
          region = var.region
          view   = "table"
          query  = "SOURCE '${var.log_group_name}' | fields @timestamp, @message | filter @message like /ERROR|CRITICAL|Traceback/ | sort @timestamp desc | limit 20"
        }
      },
    ]
  })
}
