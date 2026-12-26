# Runbook: Laptop Homelab Daily Power Lifecycle

- **Applies To:** WSL2 / Docker Desktop Homelab (`proxy` + `observability`)
- **Severity:** Operational / Routine
- **Last Verified:** 2026-12-25

## Symptom
Routine start-of-session bring-up, end-of-night laptop shutdown, or recovering containers after Windows slept or rebooted unexpectedly.

## Safe Triage (Read-Only First)
Check container states and confirm persistent volumes exist before making changes:

```bash
./scripts/lab.sh status
docker volume ls
```

## Remediation Steps
1. **Start of session (bring stacks up in dependency order):**
   ```bash
   ./scripts/lab.sh up
   ```
   Starts `compose/proxy` first (creating `homelab-proxy`), then starts `compose/observability`.

2. **End of night (graceful shutdown before powering off Windows):**
   ```bash
   ./scripts/lab.sh down
   ```
   Stops `observability` first so Prometheus flushes its TSDB cleanly, then stops `proxy`.
   > **Warning:** Never pass `-v` (`docker compose down -v`) for routine shutdowns—that permanently wipes `prometheus_data` and `grafana_data`.

3. **Recovering from an unexpected Windows sleep or crash:**
   ```bash
   ./scripts/lab.sh down
   ./scripts/lab.sh up
   ```
   Note: Overnight blank gaps in Prometheus/Grafana graphs are expected on an on-demand laptop lab (`ADR-0003`).

## Verify Recovery
Confirm all 5 `homelab-*` containers are `Up` and endpoints respond:

```bash
./scripts/lab.sh status
curl -fsS http://prometheus.localhost:8080/-/healthy
curl -fsS http://grafana.localhost:8080/api/health
```

## Escalation / Follow-Up
If a container fails to recover or data corruption occurs, inspect `docker logs <container>` and open a postmortem using `postmortems/_template.md`.
