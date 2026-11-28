# 5. Datos

## RDS PostgreSQL

| Parametro | Valor |
|---|---|
| Motor | PostgreSQL 16 (ultima version menor) |
| Clase | `db.t4g.micro` |
| Almacenamiento | 20 GB gp3, cifrado |
| Alta disponibilidad | No (`multi_az = false`) |
| Acceso | Solo desde el security group de las tareas, subredes privadas |
| Base inicial | `erp` |
| Usuario maestro | `odoo`; la clave la genera y rota RDS (`manage_master_user_password`) |
| Logs a CloudWatch | `postgresql` y `upgrade` |
| Backups | Automaticos, retencion de 1 dia |
| Al destruir | Sin snapshot final y sin proteccion contra borrado (ambiente academico) |

La clave maestra **nunca pasa por el codigo ni por el estado de Terraform**: el servicio la lee de Secrets Manager.

## Estado de Terraform

| Elemento | Detalle |
|---|---|
| Bucket | `odoo-cicd-tfstate-<cuenta>`, con versionado (se conservan 90 dias las versiones antiguas), cifrado y solo TLS |
| Clave | `odoo-cicd/terraform.tfstate` |
| Bloqueo | Tabla DynamoDB `odoo-cicd-tflock` |

El estado del `bootstrap/` es local y no esta en git.

## Adjuntos y sesiones

Odoo guarda los adjuntos en la base de datos (`ir_attachment.location = db`), porque el disco de Fargate se pierde al reiniciar la tarea. Las sesiones de usuario se guardan en el disco local: con una sola tarea no hay problema; con varias harian falta sesiones persistentes (por ejemplo, Redis).

## Restaurar

1. En RDS, restaura la instancia al momento deseado dentro de la retencion.
2. Importa la instancia restaurada en el estado o cambia el endpoint. Para este trabajo basta con recrear el ambiente con `terraform apply`.
