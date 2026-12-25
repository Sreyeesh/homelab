#!/usr/bin/env bash
set -euo pipefail

echo "==> 1. Checking Bash scripts..."
shellcheck scripts/*.sh .githooks/*

echo "==> 2. Checking Docker Compose files..."
for file in compose/*/docker-compose.yml; do
  if [ -f "$file" ]; then
    echo "  Checking $file"
    docker compose -f "$file" config -q
  fi
done

echo "==> All checks passed!"
