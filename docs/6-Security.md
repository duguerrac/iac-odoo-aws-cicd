# 6. Seguridad

## Identidades

| Identidad | Permisos | Quien la usa |
|---|---|---|
| `odoo-cicd-gha-plan` | `ReadOnlyAccess` | Workflows de PR. Confianza OIDC solo para `...:pull_request` |
| `odoo-cicd-gha-apply` | `PowerUserAccess` + IAM limitado a roles `odoo-cicd-*` | `apply` y `destroy`. Confianza OIDC solo para `...:environment:production` |
| `odoo-cicd-ecs-exec` | `AmazonECSTaskExecutionRolePolicy` + lectura de 2 secretos | ECS al arrancar las tareas |

- **Sin llaves de acceso:** GitHub obtiene credenciales temporales por OIDC.
- **`sub` inmutable:** el rol se vincula a los IDs numericos del propietario y del repo, asi que renombrar o transferir el repo no hereda el acceso.
- **Environment `production`:** exige revision manual y solo acepta despliegues desde `main`.

## Red

- El ALB es lo unico expuesto (puerto 80). Las tareas solo reciben del ALB y RDS solo de las tareas.
- RDS esta en subredes privadas, con `publicly_accessible = false` y sin ruta a Internet.
- No hay SSH en ningun punto.

## Secretos

| Secreto | Quien lo crea | Donde esta |
|---|---|---|
| Clave maestra de PostgreSQL | RDS | Secrets Manager (`rds!db-...`) |
| Clave del `admin` de Odoo | Terraform (`random_password`) | Secrets Manager `odoo-cicd/odoo-admin-password` |

El estado de Terraform contiene la clave del admin, por eso el bucket esta cifrado, versionado, bloqueado al publico y solo acepta TLS.

## Escaneo

`tflint` (bloquea) y `trivy` (informativo) corren en cada PR.

## Mejoras pendientes

| Tema | Hoy | Para produccion |
|---|---|---|
| Cifrado en transito hacia el usuario | Solo HTTP | Certificado de ACM, dominio y listener HTTPS 443 con redireccion |
| Tareas con IP publica | Si, sin puertos abiertos | NAT Gateway o VPC endpoints y subredes privadas |
| Rol `apply` | PowerUser + IAM acotado | Politica con los servicios exactos |
| RDS | Una zona, sin proteccion de borrado | `multi_az` y `deletion_protection` |
| Registro de usuarios de Odoo | Por defecto | Deshabilitar el registro publico |
| WAF | No | AWS WAF delante del ALB |
