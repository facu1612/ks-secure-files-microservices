#!/bin/bash
set -euo pipefail

NAMESPACE=${1:-testing}

echo "Deleting ingress..."
kubectl delete ingress file-manage \
  -n "$NAMESPACE" \
  --ignore-not-found

echo "Deleting deployment..."
kubectl delete deployment file-manage \
  -n "$NAMESPACE" \
  --ignore-not-found

echo "Deleting service..."
kubectl delete service file-manage \
  -n "$NAMESPACE" \
  --ignore-not-found

echo "Deleting configmap..."
kubectl delete configmap file-manage-config \
  -n "$NAMESPACE" \
  --ignore-not-found

echo "Waiting ingress cleanup..."
sleep 10

echo "Remaining resources:"
kubectl get all -n "$NAMESPACE"

echo "Done."