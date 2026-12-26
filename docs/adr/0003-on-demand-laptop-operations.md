# ADR-0003: On-Demand Laptop Homelab Operations & 24/7 Upgrade Path

- **Status:** Accepted
- **Date:** 2026-12-24
- **Related RFC:** [RFC-0002: On-Demand Laptop Homelab Lifecycle Operations](../rfcs/0002-laptop-lifecycle-operations.md)

## Context
The homelab currently runs on a Windows/WSL2 laptop that is powered off every night to preserve battery health. Running containers with `restart: unless-stopped` causes Docker Desktop to auto-start the entire stack on every Windows boot (draining RAM and battery even when the lab isn't in use), and shutting down Windows abruptly while stateful containers are writing can cause dirty TSDB or database recovery.

## Decision
Adopt a **two-phase operating model**:

### Phase 1 (Now): On-Demand Laptop Operations
- Operate the homelab on-demand using a single lifecycle controller (`scripts/lab.sh up|down|status`).
- Run `docker compose down` (**never `-v`**) before shutting down the laptop so containers flush writes cleanly, stop cleanly (zero idle battery/RAM drain on next boot), and preserve all persistent named Docker volumes (`prometheus_data`, `grafana_data`, future `postgres_data`).
- Accept overnight gaps in Prometheus graphs as normal behavior on an on-demand laptop lab, and use `for: 1m+` alert windows to avoid wake-up noise.

### Phase 2 (Later): Seamless Migration to a 24/7 Always-On Host
When 24/7 uptime (always-available iPad intranet, overnight monitoring/alerts, continuous Uptime Kuma checks) becomes a priority, migrate unchanged Docker Compose stacks to a dedicated low-power host:

| Option | Typical Cost | Power Draw | Best For |
| :--- | :--- | :--- | :--- |
| **Used Mini-PC** *(Intel N100 / ThinkCentre / OptiPlex)* | ~$80–$150 one-time | ~6–10W | Best long-term Proxmox / Ubuntu Server homelab with room for Kubernetes |
| **Raspberry Pi 4 / 5** | ~$60–$90 one-time | ~3–5W | Ultra-low-power ARM Docker host |
| **Low-Cost Cloud VPS** *(Hetzner / DigitalOcean / Oracle Free)* | $0–$5/month | 0W at home | Zero home hardware or router dependencies; pairs natively with Tailscale |

## Consequences
### Positive
- Zero extra hardware spend during Milestone 1 learning.
- Preserves laptop battery life while keeping all dashboards, credentials, and metrics intact in Docker volumes.
- **Zero-rework portability:** Because every service is defined as Docker Compose + Git IaC, moving from Phase 1 to Phase 2 is simply `git clone` + `./scripts/lab.sh up`.

### Tradeoffs
- Services are unavailable on iPad/laptop while the laptop is powered off.
- Requires running a 1-second `down` command before shutting down the laptop for cleanest state.
