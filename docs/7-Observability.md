# 7. Observabilidad

Todo se crea desde `infra/modules/monitoring` y `infra/modules/ecs`: no hay nada configurado a mano en la consola.

## Dashboard

`odoo-cicd-erp` en CloudWatch (la URL sale en `terraform output dashboard_url`):

| Widget | Metricas |
|---|---|
| Estado de las alarmas | Las 8 alarmas |
| ALB: peticiones y errores | `RequestCount`, `HTTPCode_Target_5XX_Count`, `HTTPCode_Target_4XX_Count` |
| ALB: latencia | `TargetResponseTime` p50, p95 y p99 |
| ALB: tareas sanas | `HealthyHostCount`, `UnHealthyHostCount` |
| ECS | CPU y memoria del servicio |
| RDS | CPU, conexiones, almacenamiento libre y memoria disponible |
| Logs de Odoo | Consulta de Logs Insights con `ERROR`, `CRITICAL` y `Traceback` |

## Alarmas

Todas notifican al tema SNS `odoo-cicd-alerts`, tanto al pasar a alarma como al recuperarse.

| Alarma | Condicion | Que indica |
|---|---|---|
| `alb-5xx` | 5 o mas errores 5xx en 5 min | Odoo falla |
| `alb-sin-tareas-sanas` | 0 tareas sanas durante 3 min | El ERP esta caido |
| `alb-latencia-p95` | p95 mayor a 3 s durante 10 min | Lentitud |
| `ecs-cpu` | CPU mayor a 80 % durante 10 min | Tarea saturada |
| `ecs-memoria` | Memoria mayor a 85 % durante 10 min | Riesgo de que maten la tarea |
| `rds-cpu` | CPU mayor a 80 % durante 10 min | Base saturada |
| `rds-conexiones` | Mas de 80 conexiones | Cerca del limite de la instancia |
| `rds-almacenamiento` | Menos de 2 GiB libres | Disco de la base por llenarse |

Para recibir correos, agrega direcciones en `alert_emails` de `infra/env/prod.tfvars`. Cada persona debe confirmar la suscripcion en el correo que envia AWS.

## Logs

- **Odoo:** log group `/ecs/odoo-cicd` (retencion de 7 dias). Prefijo `odoo` para el servicio e `init` para la inicializacion.
- **RDS:** `/aws/rds/instance/odoo-cicd-pg/postgresql` y `/upgrade`.

## Runbooks

| Sintoma | Que revisar |
|---|---|
| `alb-sin-tareas-sanas` | Eventos del servicio de ECS y logs de Odoo con prefijo `odoo` |
| `alb-5xx` | Logs de Odoo; conexiones y CPU de RDS |
| La tarea de inicializacion falla | Logs con prefijo `init`; que la clave del secreto de RDS exista |
| `rds-conexiones` | Aumentar la clase de instancia o limitar las conexiones de Odoo (`--db_maxconn`) |

## No incluido

No hay *uptime check* externo ni Container Insights (tiene costo adicional por metricas).
