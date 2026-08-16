#!/bin/bash
set -euo pipefail

NAMESPACE=${1:-testing}
ENV_FILE=${2:-.env}

if [ ! -f "$ENV_FILE" ]; then
  echo "No existe el archivo $ENV_FILE"
  exit 1
fi

export $(grep -v '^#' "$ENV_FILE" | xargs)

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

envsubst < configmap.yaml | kubectl apply -n "$NAMESPACE" -f -
envsubst < deployment.yaml | kubectl apply -n "$NAMESPACE" -f -
envsubst < serviceaccount.yaml | kubectl apply -n "$NAMESPACE" -f -
kubectl apply -n "$NAMESPACE" -f service.yaml

kubectl rollout status deployment/file-manage -n "$NAMESPACE"

# envsubst < ingress.yaml | kubectl apply -n "$NAMESPACE" -f -