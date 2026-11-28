# 4. Aplicacion

La aplicacion es **Odoo 18 Community**. No hay un repo de la app: se usa la imagen oficial sin modificar (`public.ecr.aws/docker/library/odoo:18.0`, espejo de la de Docker Hub).

## Como arranca

El entrypoint oficial arma la conexion a la base con las variables `HOST`, `PORT`, `USER` y `PASSWORD`. Terraform las inyecta asi:

| Variable | Origen |
|---|---|
| `HOST`, `PORT` | Endpoint de RDS |
| `USER` | `db_username` (`odoo`) |
| `PASSWORD` | Campo `password` del secreto que crea RDS en Secrets Manager |

El servicio arranca con:

```
odoo -d erp --db-filter=^erp$ --no-database-list --proxy-mode --workers=0
```

- `--no-database-list` y `--db-filter` ocultan el gestor de bases de datos.
- `--proxy-mode` hace que Odoo confie en las cabeceras `X-Forwarded-*` del ALB.

## Inicializacion (tarea de un solo uso)

Antes de crear el servicio, Terraform lanza la tarea `odoo-cicd-odoo-init` (2 vCPU, 4 GB) y espera a que termine bien. Esa tarea:

1. Instala los modulos de `odoo_modules` con `--without-demo=all --load-language=es_419`.
2. **Solo la primera vez** (marca `iac.bootstrapped`): pone la clave del `admin` desde Secrets Manager, el idioma es_419 y guarda los adjuntos en la base de datos.

Se vuelve a ejecutar si cambian la imagen o los modulos. Si falla, el apply se detiene y el servicio no se crea.

## Ver la clave del admin

```bash
aws secretsmanager get-secret-value --region us-east-2 \
  --secret-id odoo-cicd/odoo-admin-password --query SecretString --output text
```

El usuario es `admin`.

## Agregar un modulo

1. Agrega su nombre a `odoo_modules` en `infra/env/prod.tfvars`.
2. PR -> plan -> merge -> aprobar el apply. La tarea de inicializacion vuelve a correr e instala el modulo.

## Limitaciones

- Una sola tarea y sin canal de chat en vivo (`--workers=0`).
- Los modulos propios (codigo Python) requeririan construir una imagen propia: seria la Opcion A (CI/CD de la aplicacion), no implementada.
