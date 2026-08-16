# EKS Terraform CI/CD

Proyecto de referencia para desplegar dos microservicios FastAPI en Amazon EKS usando Terraform, ECR, S3, Cognito, Route 53, ACM, AWS Load Balancer Controller, ExternalDNS e IRSA.

## Que incluye

- `auth`: API FastAPI para registro, confirmacion y login de usuarios contra Amazon Cognito.
- `file-manage`: API FastAPI para generar URLs prefirmadas de carga/descarga, listar y borrar archivos en S3.
- `modules/`: modulos Terraform reutilizables para VPC, EKS, add-ons, S3, Cognito, ECR, DNS e IRSA.
- `environment/testing` y `environment/staging`: composicion de infraestructura por ambiente.
- `bootstrap/*/state`: creacion del bucket S3 para almacenar el estado remoto de Terraform.
- `k8s/`: manifiestos Kubernetes para desplegar los microservicios, ConfigMaps, ServiceAccount, Services e Ingress.
- `deploy-infra.sh`: wrapper para ejecutar Terraform por componente.
- `app/deploy-microservices.sh`: build, tag y push de imagenes Docker a ECR.

## Arquitectura

El flujo esperado es:

1. Terraform crea el bucket remoto de estado por ambiente.
2. Terraform crea la VPC con subnets publicas/privadas, NAT Gateway y endpoint S3.
3. Terraform crea EKS sobre las subnets privadas.
4. Terraform crea S3, Cognito, ECR y DNS.
5. Terraform instala add-ons con Helm:
   - AWS Load Balancer Controller para crear ALB desde Ingress.
   - ExternalDNS para crear/actualizar records de Route 53.
6. Terraform crea un rol IRSA para que el ServiceAccount `file-manage` pueda acceder a S3.
7. Las imagenes de `auth` y `file-manage` se publican en ECR.
8. Kubernetes despliega los servicios y expone las rutas por ALB:
   - `/auth`
   - `/file-manage`

## Estructura

```text
.
+-- app/
|   +-- auth/
|   +-- file-manage/
|   +-- deploy-microservices.sh
+-- bootstrap/
|   +-- testing/state/
|   +-- staging/state/
+-- environment/
|   +-- testing/
|   +-- staging/
+-- k8s/
|   +-- auth/
|   +-- file-manage/
|   +-- ingress.yaml
+-- modules/
+-- deploy-infra.sh
```

## Prerequisitos

Herramientas locales:

- Terraform `>= 1.6.0`
- AWS CLI configurado
- Docker y Docker Compose
- kubectl
- Helm, requerido por Terraform para los add-ons
- `envsubst`, normalmente incluido en `gettext`
- Python 3.12, si se ejecutan las APIs sin Docker

Acceso AWS requerido:

- Permisos para crear VPC, EKS, IAM, S3, ECR, Cognito, Route 53 y ACM.
- Una zona publica existente en Route 53 para el dominio configurado, por defecto `fpesoa.net`.
- Credenciales locales disponibles por variables de entorno o perfil de AWS.

## Ambientes

El proyecto trae dos ambientes:

| Ambiente | Region | Cluster | Bucket tfstate | Bucket uploads | API |
| --- | --- | --- | --- | --- | --- |
| `testing` | `us-east-1` | `eks-testing` | `testing-tfstate-kuber` | `fpesoa-testing-uploads` | `api.fpesoa.net` |
| `staging` | `us-east-1` | `eks-staging` | `staging-tfstate-kuber` | `fpesoa-staging-uploads` | `staging-api.fpesoa.net` |

Los valores se pueden cambiar en los `terraform.tfvars`, `backend-*.hcl` y manifiestos Kubernetes correspondientes.

## APIs

### Auth

Base local por defecto:

```text
http://localhost:8000/auth/api/v1
```

Endpoints:

- `GET /health`
- `POST /signup`
- `POST /login`
- `POST /confirm`

Ejemplo de registro:

```bash
curl -X POST http://localhost:8000/auth/api/v1/signup \
  -H "Content-Type: application/json" \
  -d '{"username":"user@example.com","email":"user@example.com","password":"Password123"}'
```

Ejemplo de login:

```bash
curl -X POST http://localhost:8000/auth/api/v1/login \
  -H "Content-Type: application/json" \
  -d '{"username":"user@example.com","password":"Password123"}'
```

### File Manage

Base local por defecto:

```text
http://localhost:8001/file-manage/api/v1
```

Endpoints:

- `GET /health`
- `POST /upload-url`
- `GET /`
- `GET /download-url?key=<s3-key>`
- `DELETE /?key=<s3-key>`

Los endpoints de archivos requieren `Authorization: Bearer <access_token>` emitido por Cognito.

Ejemplo para pedir una URL de upload:

```bash
curl -X POST http://localhost:8001/file-manage/api/v1/upload-url \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"filename":"documento.pdf","content_type":"application/pdf"}'
```

Tipos permitidos por la aplicacion:

- `pdf`
- `png`
- `jpg`
- `jpeg`

## Configuracion local

Las APIs no usan mocks locales: aun en local se conectan a AWS Cognito y S3. Primero se necesita infraestructura creada en AWS o recursos equivalentes ya existentes.

### Variables de `auth`

Crear `app/auth/.env`:

```env
PORT=8000
AWS_REGION=us-east-1
COGNITO_USER_POOL_ID=<user-pool-id>
COGNITO_CLIENT_ID=<client-id>
```

### Variables de `file-manage`

Crear `app/file-manage/.env`:

```env
PORT=8001
AWS_REGION=us-east-1
BUCKET_NAME=fpesoa-testing-uploads
PRESIGNED_URL_EXPIRATION=300
AWS_PROFILE=<opcional>
COGNITO_USER_POOL_ID=<user-pool-id>
COGNITO_CLIENT_ID=<client-id>
```

Si usas variables de entorno en vez de perfil, omiti `AWS_PROFILE` y asegurate de tener `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` y, si aplica, `AWS_SESSION_TOKEN`.

### Ejecutar con Python

Auth:

```bash
cd app/auth
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
set -a
source .env
set +a
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

File Manage:

```bash
cd app/file-manage
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
set -a
source .env
set +a
uvicorn main:app --host 0.0.0.0 --port 8001 --reload
```

### Ejecutar con Docker Compose

Auth:

```bash
cd app/auth
docker compose up --build
```

File Manage:

```bash
cd app/file-manage
docker compose up --build
```

Nota: actualmente `app/file-manage/docker-compose.yml` mapea `${PORT}:8000`, pero la app escucha en `8001`. Para usar compose con `file-manage`, alinear el puerto interno a `8001` o ejecutar el servicio con Python como se muestra arriba.

## Despliegue de infraestructura en AWS

### 1. Configurar credenciales

Ejemplo:

```bash
aws configure
aws sts get-caller-identity
```

Tambien podes usar perfiles:

```bash
export AWS_PROFILE=<perfil>
export AWS_REGION=us-east-1
```

### 2. Crear el backend remoto de Terraform

Este paso se ejecuta una sola vez por ambiente. Terraform crea el bucket S3 que luego usan los componentes con `backend-<ambiente>.hcl`.

Testing:

```bash
cd bootstrap/testing/state
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

Staging:

```bash
cd bootstrap/staging/state
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

### 3. Revisar variables del ambiente

Antes de aplicar, revisar:

- `environment/<ambiente>/<componente>/terraform.tfvars`
- `environment/<ambiente>/<componente>/backend-<ambiente>.hcl`

Especialmente:

- `aws_region`
- `environment`
- rangos CIDR de VPC
- nombre del cluster
- dominio principal y dominio de API
- nombre de buckets S3
- bucket de remote state

### 4. Aplicar componentes Terraform

El script `deploy-infra.sh` recibe:

```bash
./deploy-infra.sh <ambiente> <componente> <accion>
```

Valores validos:

- Ambientes: `testing`, `staging`
- Componentes: `vpc`, `eks`, `addons`, `s3`, `cognito`, `ecr`, `dns`, `irsa`
- Acciones: `init`, `plan`, `apply`, `destroy`

Orden recomendado para crear un ambiente:

```bash
./deploy-infra.sh testing vpc apply
./deploy-infra.sh testing eks apply
./deploy-infra.sh testing dns apply
./deploy-infra.sh testing addons apply
./deploy-infra.sh testing s3 apply
./deploy-infra.sh testing cognito apply
./deploy-infra.sh testing ecr apply
./deploy-infra.sh testing irsa apply
```

Para `staging`, cambiar `testing` por `staging`.

Notas de dependencias:

- `eks` lee outputs remotos de `vpc`.
- `addons` lee outputs remotos de `eks`, `vpc` y `dns`.
- `irsa` lee outputs remotos de `eks` y `s3`.
- `dns` requiere que la hosted zone publica del dominio ya exista en Route 53.

### 5. Configurar kubectl

Testing:

```bash
aws eks update-kubeconfig --region us-east-1 --name eks-testing
kubectl get nodes
```

Staging:

```bash
aws eks update-kubeconfig --region us-east-1 --name eks-staging
kubectl get nodes
```

## Build y push de imagenes a ECR

Primero crear los repositorios con Terraform:

```bash
./deploy-infra.sh testing ecr apply
```

El script se ejecuta desde `app/`:

```bash
cd app
./deploy-microservices.sh testing auth patch
./deploy-microservices.sh testing file-manage patch
```

El tercer parametro define el incremento semantico de version:

- `patch`
- `minor`
- `major`

El script:

1. Hace login contra ECR.
2. Busca el ultimo tag publicado.
3. Calcula el siguiente tag.
4. Construye la imagen.
5. Publica la imagen en ECR.

Importante: `app/deploy-microservices.sh` tiene `AWS_ACCOUNT_ID=180180910512` y `AWS_REGION=us-east-1` hardcodeados. Cambialos si vas a usar otra cuenta o region.

## Despliegue de microservicios en EKS

Los scripts de Kubernetes usan `envsubst`, por lo que necesitan un `.env` con los valores para reemplazar en los YAML.

### Auth

Crear `k8s/auth/.env`:

```env
ACCOUNT_ID=<aws-account-id>
AWS_REGION=us-east-1
IMAGE_TAG=<tag-publicado-en-ecr>
USER_POOL_ID=<cognito-user-pool-id>
CLIENT_ID=<cognito-client-id>
```

Desplegar:

```bash
cd k8s/auth
./deploy-auth.sh testing .env
```

### File Manage

Crear `k8s/file-manage/.env`:

```env
ACCOUNT_ID=<aws-account-id>
AWS_REGION=us-east-1
IMAGE_TAG=<tag-publicado-en-ecr>
USER_POOL_ID=<cognito-user-pool-id>
CLIENT_ID=<cognito-client-id>
BUCKET_NAME=fpesoa-testing-uploads
PRESIGNED_URL_EXPIRATION=300
IRSA_ROLE_NAME=upload-service-testing
```

Desplegar:

```bash
cd k8s/file-manage
./deploy-file-manage.sh testing .env
```

Para `staging`, usar namespace `staging`, tags de imagen correspondientes e `IRSA_ROLE_NAME=upload-service-staging`.

Nota: `k8s/ingress.yaml` tiene `namespace: testing` fijo. Si desplegas `staging`, alinear ese namespace o parametrizarlo.

### Ingress

El Ingress raiz expone:

- `/auth` hacia el Service `auth`
- `/file-manage` hacia el Service `file-manage`

Aplicar Ingress en testing:

```bash
envsubst < k8s/ingress.yaml | kubectl apply -n testing -f -
kubectl get ingress -n testing
```

El manifiesto usa:

- `ingressClassName: alb`
- `external-dns.alpha.kubernetes.io/hostname: api.fpesoa.net`
- ALB internet-facing
- listeners HTTP 80 y HTTPS 443
- redirect a HTTPS

Para que HTTPS quede completamente operativo, el ALB necesita certificado valido en ACM. El modulo `dns` crea un certificado para `api_domain_name`.

## CI/CD con GitHub Actions

El proyecto incluye dos workflows:

- `.github/workflows/infra.yml`: ejecuta Terraform por ambiente y componente.
- `.github/workflows/api-release.yml`: versiona, construye, publica en ECR y opcionalmente despliega APIs en EKS.

### Autenticacion AWS

Los workflows usan GitHub OIDC para asumir un rol IAM en AWS, sin guardar access keys en GitHub.

El rol y el proveedor OIDC se definen como IaC en:

```text
bootstrap/github-actions-oidc
```

Crear un archivo de variables a partir del ejemplo:

```bash
cp bootstrap/github-actions-oidc/terraform.tfvars.example bootstrap/github-actions-oidc/terraform.tfvars
```

Editar:

```hcl
github_owner      = "<tu-usuario-u-organizacion>"
github_repository = "<nombre-del-repo>"
```

Aplicar:

```bash
cd bootstrap/github-actions-oidc
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

Tomar el output:

```bash
terraform output -raw github_actions_role_arn
```

Configurar este secret en GitHub:

```text
AWS_ROLE_TO_ASSUME=arn:aws:iam::<account-id>:role/<github-actions-role>
```

Se recomienda crear GitHub Environments llamados `testing` y `staging`, y guardar el secret `AWS_ROLE_TO_ASSUME` en cada environment o como repository secret. Los subjects permitidos por defecto son:

- `repo:<owner>/<repo>:environment:testing`
- `repo:<owner>/<repo>:environment:staging`
- `repo:<owner>/<repo>:ref:refs/heads/main`

El rol IAM debe confiar en el proveedor OIDC de GitHub Actions y tener permisos para:

- leer/escribir Terraform state en S3
- administrar los recursos Terraform del proyecto
- leer outputs de Terraform
- publicar imagenes en ECR
- ejecutar `eks:update-kubeconfig` y operar recursos Kubernetes del cluster

Para que el workflow de APIs pueda aplicar manifiestos con `kubectl`, agregar el ARN del rol en cada EKS `terraform.tfvars`:

```hcl
github_actions_role_arn = "arn:aws:iam::<account-id>:role/github-actions-eks-terraform-ci-cd"
```

Despues aplicar de nuevo el componente EKS:

```bash
./deploy-infra.sh testing eks apply
./deploy-infra.sh staging eks apply
```

Eso crea un EKS Access Entry para el rol de GitHub Actions con `AmazonEKSClusterAdminPolicy`.

Nota: la policy del bootstrap esta pensada para demo/portfolio y cubre los servicios que Terraform y los deploys usan en este proyecto. Para produccion, conviene endurecerla por recurso, ambiente y accion.

### Workflow de infraestructura

Se ejecuta manualmente desde GitHub Actions con:

- `environment`: `testing` o `staging`
- `component`: `vpc`, `eks`, `dns`, `addons`, `s3`, `cognito`, `ecr` o `irsa`
- `action`: `plan`, `apply` o `destroy`

Ejemplo de uso:

1. Ejecutar `plan` para `testing/vpc`.
2. Revisar el output.
3. Ejecutar `apply` para `testing/vpc`.
4. Repetir el orden recomendado: `vpc`, `eks`, `dns`, `addons`, `s3`, `cognito`, `ecr`, `irsa`.

### Workflow de APIs

Se ejecuta de dos maneras:

- Manualmente con `workflow_dispatch`, eligiendo ambiente, una API concreta, tipo de version y si se despliega en EKS.
- Automaticamente en cada push a `main` que modifique `app/auth`, `app/file-manage`, `k8s/auth` o `k8s/file-manage`.

En ejecucion automatica:

- ambiente: `testing`
- version bump: `patch`
- despliegue a EKS: habilitado
- servicios: detectados por paths modificados

El workflow calcula el proximo tag semantico desde ECR, por ejemplo `1.2.4`, publica:

- `<service>:<semver>`
- `<service>:<environment>-latest`

Si `deploy_to_eks=true`, tambien:

1. actualiza kubeconfig para `eks-<environment>`
2. obtiene outputs de Cognito desde Terraform
3. obtiene el bucket S3 para `file-manage`
4. aplica ConfigMap, Deployment, ServiceAccount si corresponde y Service
5. espera el rollout del deployment

## Obtener outputs utiles

Cognito:

```bash
terraform -chdir=environment/testing/cognito output
```

ECR:

```bash
terraform -chdir=environment/testing/ecr output
```

IRSA:

```bash
terraform -chdir=environment/testing/irsa output
```

DNS:

```bash
terraform -chdir=environment/testing/dns output
```

## Validacion

Verificar pods:

```bash
kubectl get pods -n testing
kubectl get svc -n testing
kubectl get ingress -n testing
```

Health checks locales:

```bash
curl http://localhost:8000/auth/api/v1/health
curl http://localhost:8001/file-manage/api/v1/health
```

Health checks por Ingress:

```bash
curl https://api.fpesoa.net/auth/api/v1/health
curl https://api.fpesoa.net/file-manage/api/v1/health
```

Logs:

```bash
kubectl logs -n testing deployment/auth
kubectl logs -n testing deployment/file-manage
```

## Limpieza

Para borrar aplicaciones de Kubernetes:

```bash
cd k8s/auth
./destroy-auth.sh testing
```

```bash
cd k8s/file-manage
./destroy-file-manage.sh testing
```

Si aplicaste el Ingress raiz `k8s/ingress.yaml`, borrarlo aparte:

```bash
kubectl delete ingress api -n testing --ignore-not-found
```

Para destruir infraestructura, hacerlo en orden inverso al despliegue:

```bash
./deploy-infra.sh testing irsa destroy
./deploy-infra.sh testing addons destroy
./deploy-infra.sh testing ecr destroy
./deploy-infra.sh testing cognito destroy
./deploy-infra.sh testing s3 destroy
./deploy-infra.sh testing dns destroy
./deploy-infra.sh testing eks destroy
./deploy-infra.sh testing vpc destroy
```

Antes de destruir S3 o ECR, asegurate de que no haya objetos/imagenes bloqueando el borrado.

## Consideraciones conocidas

- Los servicios locales dependen de AWS real para Cognito y S3.
- `file-manage` valida tokens Cognito cargando JWKS al iniciar la aplicacion; si las variables de Cognito son incorrectas, el servicio puede fallar durante startup.
- El script de imagenes usa cuenta AWS y region hardcodeadas.
- El Docker Compose de `file-manage` requiere revisar el mapeo de puertos porque la app escucha en `8001`.
- Para ambientes distintos de `testing`, revisar el namespace fijo en `k8s/ingress.yaml`.
