# Homelab

My Docker and Linux homelab. Compose stacks, Prometheus alerts, Grafana dashboards, runbooks, and CI checks all live in Git so I can tear down and rebuild the stack without manual UI setup.

## Architecture (Sprint 1)

```mermaid
flowchart LR
    Browser["Local Browser<br/>http://*.localhost:8080"]

    subgraph ProxyNet["Docker Network: homelab-proxy"]
        Caddy["homelab-caddy<br/>Reverse Proxy (127.0.0.1:8080)"]
        Grafana["homelab-grafana<br/>Provisioned Dashboards (:3000)"]
        Prom["homelab-prometheus<br/>Metrics + alerts.yml (:9090)"]
    end

    subgraph ObsNet["Docker Network: homelab-observability"]
        NE["homelab-node-exporter<br/>Host CPU / RAM / Disk (:9100)"]
        CA["homelab-cadvisor<br/>Container Metrics (:8080)"]
    end

    Browser -->|"HTTP :8080"| Caddy
    Caddy -->|"grafana.localhost"| Grafana
    Caddy -->|"prometheus.localhost"| Prom
    Grafana -->|"PromQL (uid: prometheus)"| Prom
    Prom -->|"Scrape 15s"| NE
    Prom -->|"Scrape 15s"| CA
```

## What's Running
- **Reverse Proxy:** Caddy (`compose/proxy/`) routes `grafana.localhost:8080` and `prometheus.localhost:8080` over the `homelab-proxy` Docker network so backend ports stay internal.
- **Monitoring & Alerts:** Prometheus scrapes `node-exporter` and `ghcr.io/google/cadvisor:0.55.1`, evaluates 4 alert rules (`TargetDown`, `HostHighDiskUsage`, `HostHighMemoryUsage`, `ContainerHighMemoryUsage`), and feeds a 6-panel Grafana dashboard provisioned from Git (`compose/observability/`).
- **Lifecycle Script:** `scripts/lab.sh up|down|status` brings stacks up and down in order without touching persistent volumes.
- **Git & CI:** Local `.githooks/pre-push` hook and a GitHub Ruleset on `main` require PRs, passing `shellcheck` + `docker compose config` CI checks, squash-merges, and post build results to Slack (`#dev-log`).

## Quick Start

```bash
# Install local pre-push validation hooks
./scripts/install-hooks.sh

# Start proxy + observability stacks in order
./scripts/lab.sh up

# Check live container health
./scripts/lab.sh status

# Validate Bash scripts and Compose configs locally (same check as CI)
./scripts/validate-repo.sh

# Stop cleanly (preserves persistent Prometheus & Grafana volumes)
./scripts/lab.sh down
```

- **Grafana:** `http://grafana.localhost:8080` *(default local login: `admin` / `admin` → Dashboards → Homelab → Homelab Laptop Health)*
- **Prometheus:** `http://prometheus.localhost:8080` *(Alerts: `/alerts`, Targets: `/targets`)*

## Engineering Documentation

| Area | Path | Description |
| :--- | :--- | :--- |
| **Sprint Roadmap** | [SPRINTS.md](SPRINTS.md) | 4-sprint Milestone 1 board (`HL-01`–`HL-15`) + Sprint 5 Kubernetes |
| **Engineering Docs** | [docs/README.md](docs/README.md) | Index of ADRs (`0001`–`0003`) and RFCs (`0001`–`0002`) |
| **SRE Runbooks** | [runbooks/](runbooks/) | Read-only-first remediation guides (`high-disk-usage.md`, `laptop-power-lifecycle.md`) |
| **Postmortems** | [postmortems/](postmortems/) | Blameless incident write-ups & templates |
| **CI Pipeline** | [.github/workflows/ci.yml](.github/workflows/ci.yml) | Automated `shellcheck`, Compose config validation, and Slack alerts |

## Tech Stack
- **Containers & Networking:** Docker Compose, Caddy, Linux (WSL2)
- **Observability:** Prometheus, Grafana (provisioned datasources & dashboards), Node Exporter, cAdvisor
- **Automation & CI/CD:** Bash (`shellcheck`), GitHub Actions, GitHub Rulesets, Git Hooks, Slack Webhooks
- **Roadmap (Sprints 2–5):** PostgreSQL + automated DR backup/restore drills, Ansible, OpenTofu (Terraform), and Kubernetes (`k3d`)
