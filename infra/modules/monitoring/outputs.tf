output "dashboard_url" {
  description = "URL del dashboard en la consola de CloudWatch"
  value       = "https://${var.region}.console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards:name=${aws_cloudwatch_dashboard.erp.dashboard_name}"
}

output "sns_topic_arn" {
  description = "Topico SNS de las alarmas"
  value       = aws_sns_topic.alerts.arn
}
