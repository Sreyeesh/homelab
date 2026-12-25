#!/usr/bin/env bash
set -euo pipefail

git config core.hooksPath .githooks
chmod +x .githooks/pre-push
echo "Git hooks enabled (.githooks/pre-push)."
