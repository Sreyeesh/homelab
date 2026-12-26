# RFC-0002: On-Demand Laptop Homelab Lifecycle Operations

- **Status:** Implemented
- **Date:** 2026-12-24
- **Related ADR:** [ADR-0003: On-Demand Laptop Homelab Operations & 24/7 Upgrade Path](../adr/0003-on-demand-laptop-operations.md)

---

## 1. Goal
Provide a simple, battery-friendly, graceful startup and shutdown workflow for running the WSL2 homelab on a laptop that is powered off every night—without losing dashboards, passwords, or metrics stored in named Docker volumes.

## 2. Operational Flow

```mermaid
flowchart LR
    Morning["Start Studying / Using Lab"] -->|"./scripts/lab.sh up"| ProxyUp["1. Start homelab-proxy<br/>(Caddy + network)"]
    ProxyUp --> ObsUp["2. Start observability<br/>(Prometheus, Exporters, Grafana)"]
    ObsUp --> Work["Active Session<br/>Dashboards & Drills"]
    Work -->|"Before Shutting Down Laptop<br/>./scripts/lab.sh down"| ObsDown["1. Gracefully stop observability<br/>(flushes TSDB; keeps volumes)"]
    ObsDown --> ProxyDown["2. Stop proxy<br/>(0% RAM / 0% battery drain)"]
    ProxyDown --> Sleep["Power Off Laptop Safely"]
```

## 3. Proposed Implementation Changes

### A. Lifecycle Controller (`scripts/lab.sh` — NEW)
A short, readable, `shellcheck`-clean Bash script supporting `up`, `down`, and `status` from any working directory:
- **`up`:** Starts `compose/proxy` first (ensuring `homelab-proxy` exists), then starts `compose/observability` (and future stacks in dependency order), and prints live status + local URLs.
- **`down`:** Stops stacks in reverse order (`observability` → `proxy`) using `docker compose down` (**never `-v`**) so persistent volumes remain untouched and `restart: unless-stopped` does not auto-boot containers on next Windows startup.
- **`status`:** Prints all `homelab-*` container states and published ports.

```bash
#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
cmd="${1:-status}"

case "$cmd" in
  up)
    echo "==> Starting proxy..."
    docker compose -f compose/proxy/docker-compose.yml up -d
    echo "==> Starting observability..."
    docker compose -f compose/observability/docker-compose.yml up -d
    echo "==> Homelab is UP:"
    docker ps --filter "name=homelab-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    echo "URLs: http://prometheus.localhost:8080 | http://grafana.localhost:8080"
    ;;
  down)
    echo "==> Stopping observability (preserving volumes)..."
    docker compose -f compose/observability/docker-compose.yml down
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
```

### B. Daily Operating Runbook (`runbooks/laptop-power-lifecycle.md` — NEW)
Follows [runbooks/_template.md](../../runbooks/_template.md) and documents:
- Start-of-session bring-up (`./scripts/lab.sh up`)
- End-of-night graceful shutdown (`./scripts/lab.sh down` and why `-v` must never be used for routine shutdowns)
- Safe triage & recovery if Windows slept or crashed unexpectedly
- Why overnight blank gaps in Prometheus graphs are expected

### C. Optional Shell Shortcuts (`~/dotfiles/shell/.zshrc`)
```zsh
alias lab-up='~/homelab/scripts/lab.sh up'
alias lab-down='~/homelab/scripts/lab.sh down'
alias lab-status='~/homelab/scripts/lab.sh status'
```

---

## 4. Verification Plan (When Implemented)
1. `./scripts/validate-repo.sh` passes locally and in GitHub Actions CI (`shellcheck` validates `scripts/lab.sh`).
2. `./scripts/lab.sh down` stops all `homelab-*` containers while `docker volume ls` confirms `observability_prometheus_data` and `observability_grafana_data` remain intact.
3. `./scripts/lab.sh up` brings all 5 containers back cleanly in order with Grafana credentials and Prometheus metrics preserved.
