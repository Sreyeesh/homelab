# Runbook: Host High Disk Usage (`HostHighDiskUsage`)

- **Applies To:** WSL2 / Linux Homelab Host (`/` root filesystem) and Docker Engine
- **Severity:** Warning (`> 85%` for `2m`)
- **Last Verified:** 2026-12-25

## Symptom
Prometheus fires `HostHighDiskUsage` when available disk space on `/` drops below 15% (`> 85%` used) for more than 2 minutes, or the **Root Disk Usage (%)** gauge on the *Homelab Laptop Health* Grafana dashboard turns red.

If left unresolved, a 100% full disk causes Docker containers to fail writes, Prometheus TSDB corruption, and database crashes.

## Safe Triage (Read-Only First)
Run these read-only commands first to locate **what** is actually consuming space before deleting anything:

```bash
# 1. Confirm filesystem usage and free inodes
df -h /
df -i /

# 2. Check top-level directories on the root filesystem (staying on one filesystem with -x)
sudo du -xh --max-depth=1 / 2>/dev/null | sort -h

# 3. Check your home directory for large caches or build artifacts
du -xh --max-depth=1 ~ 2>/dev/null | sort -h

# 4. Inspect Docker disk consumption (images, containers, volumes, build cache)
docker system df

# 5. Check largest Docker container JSON logs (common silent disk killer)
sudo find /var/lib/docker/containers -name "*-json.log" -exec du -h {} + 2>/dev/null | sort -h | tail -n 10
```

## Remediation Steps
Only clean up the specific category identified during triage:

1. **Reclaim unused Docker build cache and dangling images (safe—never touches running containers or volumes):**
   ```bash
   docker builder prune -f
   docker image prune -f
   ```
   > **Warning:** **Never** run `docker system prune --volumes` or `docker volume prune` during routine cleanup—that permanently destroys named persistent volumes (`prometheus_data`, `grafana_data`, `postgres_data`).

2. **Remove stopped, throwaway containers (only after verifying nothing important is listed):**
   ```bash
   docker ps -a --filter "status=exited"
   docker container prune
   ```

3. **Trim oversized system journals (if `/var/log/journal` is large):**
   ```bash
   sudo journalctl --disk-usage
   sudo journalctl --vacuum-time=7d
   ```

4. **Check Prometheus TSDB retention (if `prometheus_data` grew unexpectedly):**
   Verify `--storage.tsdb.retention.time=7d` is active in `compose/observability/docker-compose.yml` (adjust retention or add `--storage.tsdb.retention.size=2GB` via a PR if disk stays tight).

5. **WSL2 Note (Windows host disk space):**
   If Linux `df -h /` shows plenty of free space inside WSL2, the Windows virtual disk (`ext4.vhdx`) may still appear large on Windows—do not delete `.vhdx` files manually; compact via `wsl --shutdown` and `Optimize-VHD` only after stopping Docker stacks cleanly.

## Verify Recovery
Confirm root disk usage is safely below `85%`, containers remain healthy, and the alert returns to `Inactive`:

```bash
df -h /
docker ps --format "table {{.Names}}\t{{.Status}}"
curl -fsS http://prometheus.localhost:8080/api/v1/alerts | jq '.data.alerts[] | {name: .labels.alertname, state: .state}'
```

Expected result: `/` usage `< 85%`, all `homelab-*` containers `Up`, and `HostHighDiskUsage` is no longer `firing`.

## Escalation / Follow-Up
- If disk fills repeatedly from container logs, enforce Docker log rotation (`max-size: "10m"`, `max-file: "3"`) on all services (tracked in `HL-04`).
- If an outage or data loss occurred, open a blameless postmortem using `postmortems/_template.md`.
