#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$PROJECT_ROOT/infra/terraform"

cd "$TF_DIR"
APP_URL="$(terraform output -raw container_app_url)"
FOUNDRY_URL="$(terraform output -raw foundry_chat_completions_url)"
MODEL="$(terraform output -raw foundry_deployment_name)"

echo "Checking Azure Container App health..."
curl -fsS "${APP_URL}/health" | python3 -m json.tool

echo "Checking app chat path through FortiAIGate..."
curl -fsS -X POST "${APP_URL}/chat" \
  -H "Content-Type: application/json" \
  -d '{"message":"Read the Q3 revenue report and summarize risks.","session_id":"smoke-test"}' \
  | python3 -m json.tool

echo "Foundry model route for FortiAIGate configuration:"
echo "  URL:   ${FOUNDRY_URL}"
echo "  Model: ${MODEL}"
