#!/bin/bash

set -euo pipefail

ENVIRONMENT="${1:-}"
MICRO_SERVICE="${2:-}"
BUMP_TYPE="${3:-patch}"

AWS_ACCOUNT_ID="180180910512"
AWS_REGION="us-east-1"
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
ECR_REPO="${ECR_REGISTRY}/${MICRO_SERVICE}"

if [[ "$ENVIRONMENT" != "testing" && "$ENVIRONMENT" != "staging" ]]; then
  echo "must provide an environment: testing or staging"
  exit 1
fi

if [[ "$MICRO_SERVICE" != "auth" && "$MICRO_SERVICE" != "file-manage" ]]; then
  echo "must provide a component: auth, file-manage"
  exit 1
fi

if [[ "$BUMP_TYPE" != "patch" && "$BUMP_TYPE" != "minor" && "$BUMP_TYPE" != "major" ]]; then
  echo "must provide a bump type: patch, minor or major"
  exit 1
fi

if [ ! -f "$MICRO_SERVICE""/Dockerfile" ]; then
  echo "Dockerfile not found"
  exit 1
fi

aws ecr get-login-password --region "$AWS_REGION" | \
docker login --username AWS --password-stdin "$ECR_REGISTRY"

TAG=$(aws ecr describe-images \
  --repository-name "$MICRO_SERVICE" \
  --region "$AWS_REGION" \
  --query 'sort_by(imageDetails[?imageTags!=null],& imagePushedAt)[-1].imageTags[0]' \
  --output text)

if [ "$TAG" = "None" ] || [ -z "$TAG" ]; then
  TAG="0.0.0"
fi

TAG_CLEAN=$(echo "$TAG" | sed 's/^v//')

if ! [[ "$TAG_CLEAN" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  TAG_CLEAN="0.0.0"
fi

MAJOR=$(echo "$TAG_CLEAN" | cut -d '.' -f1)
MINOR=$(echo "$TAG_CLEAN" | cut -d '.' -f2)
PATCH=$(echo "$TAG_CLEAN" | cut -d '.' -f3)

case "$BUMP_TYPE" in
  patch)
    PATCH=$((PATCH + 1))
    ;;
  minor)
    MINOR=$((MINOR + 1))
    PATCH=0
    ;;
  major)
    MAJOR=$((MAJOR + 1))
    MINOR=0
    PATCH=0
    ;;
esac

NEW_TAG="${MAJOR}.${MINOR}.${PATCH}"

echo "Latest tag: $TAG"
echo "New tag: $NEW_TAG"


cd "$MICRO_SERVICE"
if [ "$TAG" = "None" ] || [ -z "$TAG" ]; then
  docker build -t "$MICRO_SERVICE:$NEW_TAG" "$MICRO_SERVICE"
else 
  docker build \
  --build-arg BUILDKIT_INLINE_CACHE=1 \
  --cache-from "$ECR_REPO:$TAG" \
  -t "$MICRO_SERVICE:$NEW_TAG" .

fi




docker tag "$MICRO_SERVICE:$NEW_TAG" "$ECR_REPO:$NEW_TAG"
docker push "$ECR_REPO:$NEW_TAG"

