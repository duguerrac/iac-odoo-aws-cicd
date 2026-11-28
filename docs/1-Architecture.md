# 1. Arquitectura

Odoo 18 (ERP) en **ECS Fargate**, con **RDS PostgreSQL 16** y un **Application Load Balancer**, desplegado con **Terraform** desde **GitHub Actions**. Región `us-east-2`, prefijo de recursos `odoo-cicd`.

```mermaid
flowchart LR
    user([Usuario]) -->|HTTP 80| alb[ALB]
    subgraph vpc["VPC 10.30.0.0/16 (2 zonas)"]
        subgraph pub["Subredes publicas"]
            alb -->|8069| task["ECS Fargate<br/>Odoo 18"]
        end
        subgraph priv["Subredes privadas"]
            rds[("RDS PostgreSQL 16")]
        end
        task -->|5432| rds
    end
    task -.->|clave| sm[Secrets Manager]
    rds -.->|clave maestra| sm
    task -.-> cw[CloudWatch Logs]
    cw --> dash[Dashboard y alarmas] --> sns[SNS]
```

## Componentes

| Capa | Servicio | Detalle |
|---|---|---|
| Entrada | ALB | HTTP :80, health check en `/web/login` |
| Aplicacion | ECS Fargate | 1 tarea de 1 vCPU y 2 GB, imagen `public.ecr.aws/docker/library/odoo:18.0` |
| Datos | RDS PostgreSQL 16 | `db.t4g.micro`, 20 GB gp3 cifrado, una sola zona |
| Secretos | Secrets Manager | Clave maestra (la crea RDS) y clave del usuario `admin` de Odoo |
| Observabilidad | CloudWatch + SNS | Dashboard, 8 alarmas y logs |

## Flujo de una peticion

1. El navegador llama a la URL del ALB (`terraform output erp_url`).
2. El ALB reenvia al puerto 8069 de una tarea sana.
3. Odoo consulta PostgreSQL en el endpoint privado de RDS.
4. Los logs de Odoo van al log group `/ecs/odoo-cicd`.

## Decisiones de diseno

| Decision | Motivo | Costo de la decision |
|---|---|---|
| Tareas en subredes publicas, sin NAT | Un NAT Gateway cuesta unos USD 33 al mes; el security group solo deja entrar al ALB | Las tareas tienen IP publica (sin puertos abiertos) |
| RDS en subredes privadas sin ruta a Internet | La base nunca queda expuesta | Hay que entrar por una tarea para administrarla |
| Imagen de Odoo desde ECR Public | Evita los limites de descarga de Docker Hub | Depende de que el espejo publique las etiquetas |
| Inicializacion en una tarea de un solo uso | Instalar modulos tarda minutos; el servicio solo arranca cuando la base esta lista | Terraform ejecuta `aws ecs run-task` (necesita AWS CLI) |
| `--workers=0` | Una tarea pequena no necesita procesos multiples | Sin el canal de chat en vivo (puerto 8072) |
| Adjuntos en la base de datos | El disco de Fargate es efimero | La base crece con los archivos |
| Solo HTTP | No hay dominio ni certificado | Ver [Seguridad](6-Security.md) |
