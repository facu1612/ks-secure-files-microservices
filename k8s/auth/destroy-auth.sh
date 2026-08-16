#!/bin/bash
set -euo pipefail

NAMESPACE=${1:-testing}
kubectl delete ingress auth -n "$NAMESPACE" --ignore-not-found
kubectl delete deployment auth -n "$NAMESPACE" --ignore-not-found
kubectl delete service auth -n "$NAMESPACE" --ignore-not-found
kubectl delete configmap auth-config -n "$NAMESPACE" --ignore-not-found