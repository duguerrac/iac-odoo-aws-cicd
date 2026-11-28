# 3. CI/CD

```mermaid
flowchart LR
    pr["PR a main<br/>(infra/**)"] --> plan["infra-plan<br/>fmt, init, validate, tflint, trivy, plan"]
    main["push a main<br/>(infra/**)"] --> apply["infra-apply<br/>aprobacion<br/>init, validate, plan, apply"]
    man["manual<br/>confirm = destroy"] --> destroy["infra-destroy<br/>aprobacion<br/>destroy"]
    plan --> pc["Comentario en el PR + artefacto"]
    apply --> aws[("Stack odoo-cicd")]
```

## Bootstrap (`bootstrap/`)

Se aplica **una vez, en local** (en nuestro caso desde CloudShell). Su estado queda en local, fuera de git.

| Recurso | Nombre | Uso |
|---|---|---|
| Bucket S3 | `odoo-cicd-tfstate-<cuenta>` | Estado de `infra/`, con versionado, cifrado y solo TLS |
| Tabla DynamoDB | `odoo-cicd-tflock` | Bloqueo del estado |
| Proveedor OIDC | `token.actions.githubusercontent.com` | GitHub entra a AWS sin llaves guardadas |
| Rol `odoo-cicd-gha-plan` | Solo lectura | Lo asumen los PR |
| Rol `odoo-cicd-gha-apply` | PowerUser + IAM acotado | Lo asume solo el environment `production` |

### Puesta en marcha desde cero

1. Crea el repo en GitHub (publico, para tener aprobacion manual en el plan gratuito).
2. Obtén el prefijo del claim `sub` del repo: `gh api repos/OWNER/REPO/actions/oidc/customization/sub --jq .sub_claim_prefix`.
3. En `bootstrap/`, copia `terraform.tfvars.example` a `terraform.tfvars`, rellena los valores y ejecuta `terraform init && terraform apply`.
4. Ejecuta los comandos de la salida `github_variables_commands` para cargar las variables del repo.
5. Crea el environment `production` con un revisor obligatorio y la rama `main` como unica permitida.
6. PR con cambios en `infra/` -> `infra-plan` -> merge -> aprobar `infra-apply`.

## Workflows

| Workflow | Evento | Rol AWS | Aprobacion |
|---|---|---|---|
| `infra-plan` | PR a `main` (`infra/**`) | `gha-plan` (solo lectura) | No |
| `infra-apply` | push a `main` (`infra/**`) | `gha-apply` | **Si**, environment `production` |
| `infra-destroy` | manual (`confirm = destroy`) | `gha-apply` | **Si**, environment `production` |

Los cambios que solo tocan `docs/` o `bootstrap/` **no** disparan el apply.

### `infra-plan`

| Paso | Que hace |
|---|---|
| fmt | `terraform fmt -check -recursive -diff` |
| init, validate | Con el backend S3 |
| tflint | Preset `recommended` y ruleset `aws`. **Bloquea** el PR |
| trivy | Escaneo de configuracion, HIGH y CRITICAL. Es informativo, no bloquea |
| plan | `-lock=false`, para que un PR nunca bloquee un apply en curso. El resultado va al resumen del job, a un artefacto y a un comentario del PR |

### `infra-apply`

`init` -> `validate` -> `plan -out=tfplan` -> `apply tfplan` -> `output`. Vuelve a planificar sobre `main`, porque el plan del PR puede estar desactualizado, y aplica exactamente ese plan. Usa un grupo de concurrencia para que solo corra un apply a la vez.

### `infra-destroy`

```bash
gh workflow run infra-destroy.yml --repo duguerrac/iac-odoo-aws-cicd -f confirm=destroy
```

Se niega a correr si `confirm` no es `destroy`, y ademas requiere aprobacion.

## Aprobar un despliegue

En el run -> **Review deployments** -> `production` -> **Approve and deploy**.

## Rollback

- **Infraestructura:** revierte el commit en `main` mediante un PR, haz merge y aprueba el apply.
- **Servicio de ECS:** el *circuit breaker* devuelve la tarea anterior solo si la nueva no queda sana.

## Problemas encontrados al montarlo

| Sintoma | Causa y solucion |
|---|---|
| `Unable to resolve action aquasecurity/trivy-action@0.28.0` | Las etiquetas ahora llevan prefijo `v`. Se uso `@v0.36.0` |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | GitHub emite el `sub` con IDs numericos (`repo:owner@ID/repo@ID:...`). Se agrego `github_sub_prefix` al bootstrap |
| `tflint`: `terraform_required_version` y `terraform_required_providers` | Cada modulo necesita `required_version` y rangos de proveedor |
| `no space left on device` en CloudShell | El proveedor de AWS pesa mucho; se uso `TF_PLUGIN_CACHE_DIR` |
| CloudShell no sobrescribe archivos subidos | Borrar el archivo antes de volver a subirlo |
