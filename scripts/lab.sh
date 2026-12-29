#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
cmd="${1:-status}"

case "$cmd" in
  up)
    echo "==> Starting proxy..."
    docker compose -f compose/proxy/docker-compose.yml up -d
    echo "==> Starting app-stack..."
    docker compose -f compose/app-stack/docker-compose.yml up -d
    echo "==> Starting observability..."
    docker compose -f compose/observability/docker-compose.yml up -d
    echo "==> Homelab is UP:"
    docker ps --filter "name=homelab-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    echo "URLs: http://prometheus.localhost:8080 | http://grafana.localhost:8080 | http://linkding.localhost:8080"
    ;;
  down)
    echo "==> Stopping observability (preserving volumes)..."
    docker compose -f compose/observability/docker-compose.yml down
    echo "==> Stopping app-stack (preserving volumes)..."
    docker compose -f compose/app-stack/docker-compose.yml down
    echo "==> Stopping proxy..."
    docker compose -f compose/proxy/docker-compose.yml down
    echo "==> Homelab is DOWN (data preserved in Docker volumes)."
    ;;
  status)
    docker ps -a --filter "name=homelab-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    ;;
  *)
    echo "Usage: $0 {up|down|status}" >&2
    exit 1
    ;;
esac
