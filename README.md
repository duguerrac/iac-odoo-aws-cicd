# ERP Odoo en AWS con CI/CD (Terraform + GitHub Actions)

ERP **Odoo 18** en **ECS Fargate**, con **RDS PostgreSQL 16** y un **Application Load Balancer**, desplegado con **Terraform** desde **GitHub Actions**. Incluye un dashboard y alarmas de CloudWatch como codigo.

| | |
|---|---|
| Nube | AWS, region `us-east-2` |
| Prefijo de recursos | `odoo-cicd` |
| Pipeline | GitHub Actions (plan en PR, apply y destroy con aprobacion) |
| Base | Proyecto de clase `iacode-wp1` (WordPress en EC2), ahora con contenedores y base gestionada |

## Documentacion

| # | Documento | Contenido |
|---|---|---|
| 1 | [Architecture](docs/1-Architecture.md) | Componentes, flujo y decisiones de diseno |
| 2 | [Infrastructure](docs/2-Infrastructure.md) | Modulos, red, variables y como cambiar la infra |
| 3 | [CI/CD](docs/3-Ci-cd.md) | Bootstrap, workflows, aprobaciones y problemas encontrados |
| 4 | [Application](docs/4-Application.md) | Imagen de Odoo, inicializacion y modulos |
| 5 | [Data](docs/5-Data.md) | RDS, estado de Terraform y backups |
| 6 | [Security](docs/6-Security.md) | Roles, OIDC, red, secretos y mejoras pendientes |
| 7 | [Observability](docs/7-Observability.md) | Dashboard, alarmas, logs y runbooks |

## Estructura

```
bootstrap/        # se aplica UNA vez en local: estado remoto (S3 + DynamoDB) y roles OIDC
infra/            # stack del ERP, aplicado por GitHub Actions
  env/            # prod.tfvars (sin secretos)
  modules/        # networking · database · ecs · monitoring
.github/workflows # infra-plan · infra-apply · infra-destroy
docs/             # documentacion
```

## Inicio rapido

| Quiero... | Hago... |
|---|---|
| Cambiar la infraestructura | PR que toque `infra/` -> `infra-plan` -> merge -> aprobar `infra-apply` |
| Ver la URL del ERP | Salida `erp_url` del apply (resumen del job) |
| Ver la clave del admin | `aws secretsmanager get-secret-value --region us-east-2 --secret-id odoo-cicd/odoo-admin-password --query SecretString --output text` |
| Ver el estado del servicio | Dashboard `odoo-cicd-erp` en CloudWatch |
| Eliminar todo | `gh workflow run infra-destroy.yml -f confirm=destroy` y aprobar |
| Montarlo desde cero | [CI/CD > Puesta en marcha desde cero](docs/3-Ci-cd.md#puesta-en-marcha-desde-cero) |

> Encendido cuesta cerca de USD 0,09 por hora (ECS, RDS y ALB). Destruye el ambiente al terminar.
