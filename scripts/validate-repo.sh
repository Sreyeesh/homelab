#!/usr/bin/env bash
set -euo pipefail

# Validate the homelab repository locally and in GitHub Actions CI.
# Single source of truth: run this before pushing every branch.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "==> 1. Checking Bash scripts with ShellCheck..."
if ! command -v shellcheck >/dev/null 2>&1; then
  echo "ERROR: shellcheck is not installed." >&2
  exit 1
fi

mapfile -t sh_files < <(find scripts -type f -name '*.sh' | sort)
if ((${#sh_files[@]} == 0)); then
  echo "No shell scripts found under scripts/."
else
  for script in "${sh_files[@]}"; do
    echo "  shellcheck $script"
    shellcheck "$script"
  done
fi

echo "==> 2. Validating Docker Compose files..."
mapfile -t compose_files < <(find compose -type f \( -name 'docker-compose.yml' -o -name 'docker-compose.yaml' -o -name 'compose.yml' -o -name 'compose.yaml' \) 2>/dev/null | sort)
if ((${#compose_files[@]} == 0)); then
  echo "No Docker Compose files found yet under compose/ (skipping)."
else
  if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: docker is not installed." >&2
    exit 1
  fi
  for compose_file in "${compose_files[@]}"; do
    echo "  docker compose -f $compose_file config -q"
    docker compose -f "$compose_file" config -q
  done
fi

echo "==> All repository checks passed!"
