#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="${PROJECT_ROOT:-/Users/gyao/project/AzureAIfoundry}"
REPO="GosYao/AzureAIfoundry"

mkdir -p "$PROJECT_ROOT"
cd "$PROJECT_ROOT"

if [ ! -d .git ]; then
  git init -b main
fi

if ! git remote get-url origin >/dev/null 2>&1; then
  if gh repo view "$REPO" >/dev/null 2>&1; then
    git remote add origin "https://github.com/${REPO}.git"
  else
    gh repo create "$REPO" --public --source "$PROJECT_ROOT" --remote origin
  fi
fi

git status --short
echo "Repository ready: https://github.com/${REPO}"
