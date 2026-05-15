#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$PROJECT_ROOT/infra/terraform"
APPLY=0

if [ "${1:-}" = "--apply" ]; then
  APPLY=1
fi

cd "$TF_DIR"

terraform init -upgrade
terraform fmt -recursive
terraform validate
terraform plan -out main.tfplan

if [ "$APPLY" -eq 1 ]; then
  terraform apply main.tfplan
else
  echo "Plan written to $TF_DIR/main.tfplan"
  echo "Run scripts/deploy_infra.sh --apply to apply it."
fi
