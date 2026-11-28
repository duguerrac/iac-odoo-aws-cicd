output "state_bucket" {
  description = "Bucket S3 del estado de infra/"
  value       = aws_s3_bucket.state.bucket
}

output "lock_table" {
  description = "Tabla DynamoDB de bloqueo"
  value       = aws_dynamodb_table.lock.name
}

output "role_plan_arn" {
  description = "Rol de solo lectura para el plan de los PR"
  value       = aws_iam_role.plan.arn
}

output "role_apply_arn" {
  description = "Rol para apply y destroy (environment production)"
  value       = aws_iam_role.apply.arn
}

output "github_variables_commands" {
  description = "Comandos para cargar las variables del repositorio en GitHub"
  value       = <<-EOT
    gh variable set AWS_REGION        --repo ${local.repo} --body "${var.aws_region}"
    gh variable set STATE_BUCKET      --repo ${local.repo} --body "${aws_s3_bucket.state.bucket}"
    gh variable set AWS_ROLE_ARN_PLAN --repo ${local.repo} --body "${aws_iam_role.plan.arn}"
    gh variable set AWS_ROLE_ARN_APPLY --repo ${local.repo} --body "${aws_iam_role.apply.arn}"
  EOT
}
