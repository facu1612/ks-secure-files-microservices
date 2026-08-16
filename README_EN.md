# EKS Terraform CI/CD

Reference project for deploying two FastAPI microservices on Amazon EKS using Terraform, ECR, S3, Cognito, Route 53, ACM, AWS Load Balancer Controller, ExternalDNS, and IRSA.

## What Is Included

- `auth`: FastAPI API for user sign-up, confirmation, and login with Amazon Cognito.
- `file-manage`: FastAPI API for generating presigned upload/download URLs, listing files, and deleting files in S3.
- `modules/`: reusable Terraform modules for VPC, EKS, add-ons, S3, Cognito, ECR, DNS, and IRSA.
- `environment/testing` and `environment/staging`: infrastructure composition by environment.
- `bootstrap/*/state`: S3 bucket creation for remote Terraform state.
- `k8s/`: Kubernetes manifests for microservices, ConfigMaps, ServiceAccount, Services, and Ingress.
- `deploy-infra.sh`: wrapper script to run Terraform by component.
- `app/deploy-microservices.sh`: Docker image build, tag, and push to ECR.

## Architecture

Expected flow:

1. Terraform creates the remote state bucket for each environment.
2. Terraform creates the VPC with public/private subnets, NAT Gateway, and S3 endpoint.
3. Terraform creates EKS on the private subnets.
4. Terraform creates S3, Cognito, ECR, and DNS resources.
5. Terraform installs add-ons with Helm:
   - AWS Load Balancer Controller to create ALBs from Ingress resources.
   - ExternalDNS to create/update Route 53 records.
6. Terraform creates an IRSA role so the `file-manage` ServiceAccount can access S3.
7. The `auth` and `file-manage` images are published to ECR.
8. Kubernetes deploys the services and exposes routes through an ALB:
   - `/auth`
   - `/file-manage`

## Structure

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

## Prerequisites

Local tools:

- Terraform `>= 1.6.0`
- Configured AWS CLI
- Docker and Docker Compose
- kubectl
- Helm, required by Terraform for add-ons
- `envsubst`, usually included in `gettext`
- Python 3.12, if running the APIs without Docker

Required AWS access:

- Permissions to create VPC, EKS, IAM, S3, ECR, Cognito, Route 53, and ACM resources.
- An existing public hosted zone in Route 53 for the configured domain, `fpesoa.net` by default.
- Local credentials available through environment variables or an AWS profile.

## Environments

The project includes two environments:

| Environment | Region | Cluster | tfstate bucket | Uploads bucket | API |
| --- | --- | --- | --- | --- | --- |
| `testing` | `us-east-1` | `eks-testing` | `testing-tfstate-kuber` | `fpesoa-testing-uploads` | `api.fpesoa.net` |
| `staging` | `us-east-1` | `eks-staging` | `staging-tfstate-kuber` | `fpesoa-staging-uploads` | `staging-api.fpesoa.net` |

Values can be changed in the corresponding `terraform.tfvars`, `backend-*.hcl`, and Kubernetes manifest files.

## APIs

### Auth

Default local base URL:

```text
http://localhost:8000/auth/api/v1
```

Endpoints:

- `GET /health`
- `POST /signup`
- `POST /login`
- `POST /confirm`

Sign-up example:

```bash
curl -X POST http://localhost:8000/auth/api/v1/signup \
  -H "Content-Type: application/json" \
  -d '{"username":"user@example.com","email":"user@example.com","password":"Password123"}'
```

Login example:

```bash
curl -X POST http://localhost:8000/auth/api/v1/login \
  -H "Content-Type: application/json" \
  -d '{"username":"user@example.com","password":"Password123"}'
```

### File Manage

Default local base URL:

```text
http://localhost:8001/file-manage/api/v1
```

Endpoints:

- `GET /health`
- `POST /upload-url`
- `GET /`
- `GET /download-url?key=<s3-key>`
- `DELETE /?key=<s3-key>`

File endpoints require `Authorization: Bearer <access_token>` issued by Cognito.

Example request for an upload URL:

```bash
curl -X POST http://localhost:8001/file-manage/api/v1/upload-url \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"filename":"document.pdf","content_type":"application/pdf"}'
```

Allowed file types:

- `pdf`
- `png`
- `jpg`
- `jpeg`

## Local Configuration

The APIs do not use local mocks: even when running locally, they connect to real AWS Cognito and S3 resources. You need AWS infrastructure already created, or equivalent existing resources.

### `auth` Variables

Create `app/auth/.env`:

```env
PORT=8000
AWS_REGION=us-east-1
COGNITO_USER_POOL_ID=<user-pool-id>
COGNITO_CLIENT_ID=<client-id>
```

### `file-manage` Variables

Create `app/file-manage/.env`:

```env
PORT=8001
AWS_REGION=us-east-1
BUCKET_NAME=fpesoa-testing-uploads
PRESIGNED_URL_EXPIRATION=300
AWS_PROFILE=<optional>
COGNITO_USER_POOL_ID=<user-pool-id>
COGNITO_CLIENT_ID=<client-id>
```

If you use environment variables instead of a profile, omit `AWS_PROFILE` and make sure `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and, if needed, `AWS_SESSION_TOKEN` are available.

### Run With Python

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

### Run With Docker Compose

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

Note: `app/file-manage/docker-compose.yml` currently maps `${PORT}:8000`, but the app listens on `8001`. To use compose with `file-manage`, align the internal port to `8001` or run the service with Python as shown above.

## Deploy Infrastructure To AWS

### 1. Configure Credentials

Example:

```bash
aws configure
aws sts get-caller-identity
```

You can also use profiles:

```bash
export AWS_PROFILE=<profile>
export AWS_REGION=us-east-1
```

### 2. Create The Terraform Remote Backend

This step is run once per environment. Terraform creates the S3 bucket later used by components through `backend-<environment>.hcl`.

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

### 3. Review Environment Variables

Before applying, review:

- `environment/<environment>/<component>/terraform.tfvars`
- `environment/<environment>/<component>/backend-<environment>.hcl`

Pay special attention to:

- `aws_region`
- `environment`
- VPC CIDR ranges
- cluster name
- root domain and API domain
- S3 bucket names
- remote state bucket

### 4. Apply Terraform Components

The `deploy-infra.sh` script receives:

```bash
./deploy-infra.sh <environment> <component> <action>
```

Valid values:

- Environments: `testing`, `staging`
- Components: `vpc`, `eks`, `addons`, `s3`, `cognito`, `ecr`, `dns`, `irsa`
- Actions: `init`, `plan`, `apply`, `destroy`

Recommended order to create an environment:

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

For `staging`, replace `testing` with `staging`.

Dependency notes:

- `eks` reads remote outputs from `vpc`.
- `addons` reads remote outputs from `eks`, `vpc`, and `dns`.
- `irsa` reads remote outputs from `eks` and `s3`.
- `dns` requires the domain public hosted zone to already exist in Route 53.

### 5. Configure kubectl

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

## Build And Push Images To ECR

First create the repositories with Terraform:

```bash
./deploy-infra.sh testing ecr apply
```

Run the script from `app/`:

```bash
cd app
./deploy-microservices.sh testing auth patch
./deploy-microservices.sh testing file-manage patch
```

The third parameter defines the semantic version bump:

- `patch`
- `minor`
- `major`

The script:

1. Logs in to ECR.
2. Finds the latest published tag.
3. Calculates the next tag.
4. Builds the image.
5. Pushes the image to ECR.

Important: `app/deploy-microservices.sh` has `AWS_ACCOUNT_ID=180180910512` and `AWS_REGION=us-east-1` hardcoded. Change them if you use another account or region.

## Deploy Microservices To EKS

The Kubernetes scripts use `envsubst`, so they need a `.env` file with values to replace in the YAML files.

### Auth

Create `k8s/auth/.env`:

```env
ACCOUNT_ID=<aws-account-id>
AWS_REGION=us-east-1
IMAGE_TAG=<tag-published-to-ecr>
USER_POOL_ID=<cognito-user-pool-id>
CLIENT_ID=<cognito-client-id>
```

Deploy:

```bash
cd k8s/auth
./deploy-auth.sh testing .env
```

### File Manage

Create `k8s/file-manage/.env`:

```env
ACCOUNT_ID=<aws-account-id>
AWS_REGION=us-east-1
IMAGE_TAG=<tag-published-to-ecr>
USER_POOL_ID=<cognito-user-pool-id>
CLIENT_ID=<cognito-client-id>
BUCKET_NAME=fpesoa-testing-uploads
PRESIGNED_URL_EXPIRATION=300
IRSA_ROLE_NAME=upload-service-testing
```

Deploy:

```bash
cd k8s/file-manage
./deploy-file-manage.sh testing .env
```

For `staging`, use namespace `staging`, the corresponding image tags, and `IRSA_ROLE_NAME=upload-service-staging`.

Note: `k8s/ingress.yaml` has `namespace: testing` hardcoded. If you deploy `staging`, align that namespace or parameterize it.

### Ingress

The root Ingress exposes:

- `/auth` to the `auth` Service
- `/file-manage` to the `file-manage` Service

Apply Ingress in testing:

```bash
envsubst < k8s/ingress.yaml | kubectl apply -n testing -f -
kubectl get ingress -n testing
```

The manifest uses:

- `ingressClassName: alb`
- `external-dns.alpha.kubernetes.io/hostname: api.fpesoa.net`
- internet-facing ALB
- HTTP 80 and HTTPS 443 listeners
- redirect to HTTPS

For HTTPS to work completely, the ALB needs a valid ACM certificate. The `dns` module creates a certificate for `api_domain_name`.

## CI/CD With GitHub Actions

The project includes two workflows:

- `.github/workflows/infra.yml`: runs Terraform by environment and component.
- `.github/workflows/api-release.yml`: versions, builds, pushes to ECR, and optionally deploys APIs to EKS.

### AWS Authentication

The workflows use GitHub OIDC to assume an IAM role in AWS, without storing access keys in GitHub.

The OIDC provider and IAM role are defined as IaC in:

```text
bootstrap/github-actions-oidc
```

Create a variables file from the example:

```bash
cp bootstrap/github-actions-oidc/terraform.tfvars.example bootstrap/github-actions-oidc/terraform.tfvars
```

Edit:

```hcl
github_owner      = "<your-user-or-organization>"
github_repository = "<repository-name>"
```

Apply:

```bash
cd bootstrap/github-actions-oidc
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

Use this output:

```bash
terraform output -raw github_actions_role_arn
```

Configure this GitHub secret:

```text
AWS_ROLE_TO_ASSUME=arn:aws:iam::<account-id>:role/<github-actions-role>
```

It is recommended to create GitHub Environments named `testing` and `staging`, and store `AWS_ROLE_TO_ASSUME` in each environment or as a repository secret. The default allowed subjects are:

- `repo:<owner>/<repo>:environment:testing`
- `repo:<owner>/<repo>:environment:staging`
- `repo:<owner>/<repo>:ref:refs/heads/main`

The IAM role must trust the GitHub Actions OIDC provider and have permissions to:

- read/write Terraform state in S3
- manage the Terraform resources in this project
- read Terraform outputs
- publish images to ECR
- run `eks:update-kubeconfig` and operate Kubernetes resources in the cluster

For the API workflow to apply manifests with `kubectl`, add the role ARN to each EKS `terraform.tfvars`:

```hcl
github_actions_role_arn = "arn:aws:iam::<account-id>:role/github-actions-eks-terraform-ci-cd"
```

Then apply the EKS component again:

```bash
./deploy-infra.sh testing eks apply
./deploy-infra.sh staging eks apply
```

This creates an EKS Access Entry for the GitHub Actions role with `AmazonEKSClusterAdminPolicy`.

Note: the bootstrap policy is designed for a demo/portfolio and covers the services used by Terraform and deployments in this project. For production, harden it by resource, environment, and action.

### Infrastructure Workflow

Run it manually from GitHub Actions with:

- `environment`: `testing` or `staging`
- `component`: `vpc`, `eks`, `dns`, `addons`, `s3`, `cognito`, `ecr`, or `irsa`
- `action`: `plan`, `apply`, or `destroy`

Example usage:

1. Run `plan` for `testing/vpc`.
2. Review the output.
3. Run `apply` for `testing/vpc`.
4. Repeat the recommended order: `vpc`, `eks`, `dns`, `addons`, `s3`, `cognito`, `ecr`, `irsa`.

### API Workflow

It runs in two ways:

- Manually with `workflow_dispatch`, choosing environment, one specific API, version bump, and whether to deploy to EKS.
- Automatically on every push to `main` that changes `app/auth`, `app/file-manage`, `k8s/auth`, or `k8s/file-manage`.

In automatic runs:

- environment: `testing`
- version bump: `patch`
- EKS deployment: enabled
- services: detected from changed paths

The workflow calculates the next semantic tag from ECR, for example `1.2.4`, and publishes:

- `<service>:<semver>`
- `<service>:<environment>-latest`

If `deploy_to_eks=true`, it also:

1. updates kubeconfig for `eks-<environment>`
2. reads Cognito outputs from Terraform
3. reads the S3 bucket for `file-manage`
4. applies ConfigMap, Deployment, ServiceAccount when needed, and Service
5. waits for the deployment rollout

## Useful Outputs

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

## Validation

Check pods:

```bash
kubectl get pods -n testing
kubectl get svc -n testing
kubectl get ingress -n testing
```

Local health checks:

```bash
curl http://localhost:8000/auth/api/v1/health
curl http://localhost:8001/file-manage/api/v1/health
```

Ingress health checks:

```bash
curl https://api.fpesoa.net/auth/api/v1/health
curl https://api.fpesoa.net/file-manage/api/v1/health
```

Logs:

```bash
kubectl logs -n testing deployment/auth
kubectl logs -n testing deployment/file-manage
```

## Cleanup

To delete Kubernetes applications:

```bash
cd k8s/auth
./destroy-auth.sh testing
```

```bash
cd k8s/file-manage
./destroy-file-manage.sh testing
```

If you applied the root `k8s/ingress.yaml` Ingress, delete it separately:

```bash
kubectl delete ingress api -n testing --ignore-not-found
```

To destroy infrastructure, use the reverse deployment order:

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

Before destroying S3 or ECR, make sure there are no objects/images blocking deletion.

## Known Considerations

- Local services depend on real AWS resources for Cognito and S3.
- `file-manage` validates Cognito tokens by loading JWKS at application startup; if Cognito variables are incorrect, the service may fail during startup.
- The image script uses a hardcoded AWS account and region.
- The `file-manage` Docker Compose file needs a port mapping review because the app listens on `8001`.
- For environments other than `testing`, review the hardcoded namespace in `k8s/ingress.yaml`.
