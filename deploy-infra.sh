#!/bin/bash
set -euo pipefail

ENVIRONMENT="${1:-}"
COMPONENT="${2:-}"
ACTION="${3:-}"



if [[ "$ENVIRONMENT" != "testing" && "$ENVIRONMENT" != "staging" ]]; then

  echo "must provide an environment: testing or staging"
  exit 1
fi


VALID_COMPONENTS=("vpc" "eks" "addons" "s3" "cognito" "ecr" "dns" "irsa")

if [[ ! " ${VALID_COMPONENTS[*]} " =~ ${COMPONENT} ]]; then
  echo "must provide a component: ${VALID_COMPONENTS[*]}"
  exit 1
fi

if [[ "$ACTION" != "plan" && "$ACTION" != "apply" && "$ACTION" != "init" && "$ACTION" != "destroy" ]]; then

  echo "must provide an action: plan, apply, destroy"
  exit 1
fi

TF_DIR="environment/$ENVIRONMENT/$COMPONENT"
BACKEND_FILE="backend-${ENVIRONMENT}.hcl"
TF_STATE_REGION="${TF_STATE_REGION:-${AWS_REGION:-us-east-1}}"
export TF_VAR_environment="${TF_VAR_environment:-$ENVIRONMENT}"
export TF_VAR_aws_region="${TF_VAR_aws_region:-${AWS_REGION:-us-east-1}}"

echo "Environment: $ENVIRONMENT"
echo "Component:   $COMPONENT"
echo "Action:      $ACTION"
echo "Path:        $TF_DIR"

BACKEND_CONFIG_ARGS=(-reconfigure -upgrade)
if [[ -f "$TF_DIR/$BACKEND_FILE" ]]; then
  BACKEND_CONFIG_ARGS+=(-backend-config="$BACKEND_FILE")
else
  if [[ -z "${TF_STATE_BUCKET:-}" ]]; then
    echo "missing backend config: create $TF_DIR/$BACKEND_FILE or set TF_STATE_BUCKET"
    exit 1
  fi

  BACKEND_CONFIG_ARGS+=(
    -backend-config="bucket=$TF_STATE_BUCKET"
    -backend-config="key=$ENVIRONMENT/$COMPONENT/terraform.tfstate"
    -backend-config="region=$TF_STATE_REGION"
    -backend-config="encrypt=true"
  )

  export TF_VAR_remote_state_bucket="${TF_VAR_remote_state_bucket:-$TF_STATE_BUCKET}"
  export TF_VAR_remote_state_region="${TF_VAR_remote_state_region:-$TF_STATE_REGION}"
fi

VAR_FILE_ARGS=()
if [[ -f "$TF_DIR/terraform.tfvars" ]]; then
  VAR_FILE_ARGS=(-var-file=terraform.tfvars)
fi


terraform -chdir="$TF_DIR" init \
  "${BACKEND_CONFIG_ARGS[@]}"

terraform -chdir="$TF_DIR" fmt

TF_APPROVE_ARGS=()
if [[ "${CI:-false}" == "true" ]]; then
  TF_APPROVE_ARGS=(-auto-approve)
fi

case "$ACTION" in
  "plan")
    terraform -chdir="$TF_DIR" plan "${VAR_FILE_ARGS[@]}"
    ;;
  "apply")
    terraform -chdir="$TF_DIR" apply "${TF_APPROVE_ARGS[@]}" "${VAR_FILE_ARGS[@]}"
    ;;
  "destroy")
    terraform -chdir="$TF_DIR" destroy "${TF_APPROVE_ARGS[@]}" "${VAR_FILE_ARGS[@]}"
    ;;
esac
