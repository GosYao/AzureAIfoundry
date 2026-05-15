#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$PROJECT_ROOT/infra/terraform"
IMAGE_NAME="${IMAGE_NAME:-azure-foundry-agent}"
TAG="${TAG:-$(git -C "$PROJECT_ROOT" rev-parse --short HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"

cd "$TF_DIR"
RESOURCE_GROUP="$(terraform output -raw resource_group_name)"
CONTAINER_APP="$(terraform output -raw container_app_name)"
ACR_NAME="$(terraform output -raw acr_name)"
ACR_LOGIN_SERVER="$(terraform output -raw acr_login_server)"

cd "$PROJECT_ROOT"

az acr build \
  --registry "$ACR_NAME" \
  --image "${IMAGE_NAME}:${TAG}" \
  --image "${IMAGE_NAME}:latest" \
  .

az containerapp update \
  --resource-group "$RESOURCE_GROUP" \
  --name "$CONTAINER_APP" \
  --image "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${TAG}" \
  --registry-server "$ACR_LOGIN_SERVER" \
  --registry-identity system

echo "Deployed ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${TAG}"
