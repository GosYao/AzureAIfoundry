#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$PROJECT_ROOT/infra/terraform"

cd "$TF_DIR"
STORAGE_ACCOUNT_URL="$(terraform output -raw storage_account_url)"
CONTAINER="$(terraform output -raw reports_container_name)"
ACCOUNT_NAME="${STORAGE_ACCOUNT_URL#https://}"
ACCOUNT_NAME="${ACCOUNT_NAME%%.*}"

az storage blob upload-batch \
  --account-name "$ACCOUNT_NAME" \
  --auth-mode login \
  --destination "$CONTAINER" \
  --source "$PROJECT_ROOT/sample-data" \
  --overwrite

echo "Uploaded sample reports to ${STORAGE_ACCOUNT_URL}${CONTAINER}"
