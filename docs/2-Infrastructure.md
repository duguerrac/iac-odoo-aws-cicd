# 2. Infraestructura

El stack de `infra/` crea **42 recursos**. Cada modulo tiene su propio `versions.tf`, porque `tflint` lo exige.

## Modulos

| Modulo | Crea |
|---|---|
| `networking` | VPC, 2 subredes publicas y 2 privadas, Internet Gateway, tablas de rutas y 3 security groups encadenados |
| `database` | Grupo de subredes y la instancia RDS PostgreSQL con clave gestionada |
| `ecs` | Log group, clave del admin, rol de ejecucion, cluster, 2 definiciones de tarea, ALB, target group, listener y servicio |
| `monitoring` | Tema SNS, 8 alarmas y el dashboard |

## Cadena de seguridad en la red

```
Internet --80--> ALB (odoo-cicd-alb-sg) --8069--> tareas (odoo-cicd-task-sg) --5432--> RDS (odoo-cicd-rds-sg)
```

Cada security group solo acepta trafico del anterior.

## Variables principales

Se definen en `infra/variables.tf`, y el ambiente `prod` las fija en `infra/env/prod.tfvars` (sin secretos).

| Variable | Valor | Uso |
|---|---|---|
| `aws_region` | `us-east-2` | Region |
| `vpc_cidr` | `10.30.0.0/16` | Red |
| `odoo_image` | `public.ecr.aws/docker/library/odoo:18.0` | Version de Odoo |
| `odoo_modules` | contacts, crm, sale_management, purchase, stock, account | Modulos del ERP |
| `db_instance_class` | `db.t4g.micro` | Tamano de RDS |
| `task_cpu` / `task_memory` | 1024 / 2048 | Tamano de la tarea |
| `desired_count` | 1 | Numero de tareas |
| `alert_emails` | `[]` | Correos para las alarmas |

## Como cambiar la infraestructura

1. Crea una rama y edita `infra/`.
2. Abre un PR hacia `main`: corre `infra-plan` y comenta el resultado en el PR.
3. Haz merge: `infra-apply` espera la aprobacion y despliega ([CI/CD](3-Ci-cd.md)).

## Salidas utiles (`terraform output`)

`erp_url`, `erp_login`, `admin_password_command`, `dashboard_url`, `db_endpoint`, `ecs_cluster`, `vpc_id`.
