# Runbook: Postgres Backup & Laptop Disaster Recovery

- **Applies To:** `compose/app-stack` (`homelab-postgres` + `homelab-linkding`) and WSL2 Host
- **Severity:** Critical
- **Last Verified:** 2026-12-31
- **Targets:** RPO = 24 hours (daily backup) | Measured RTO = ~45 seconds (25s from fresh Postgres start to Linkding up, plus teardown and verification)

## Symptom
The Postgres Docker volume is wiped or corrupted, Linkding fails to read its database, or the WSL2 laptop needs to be rebuilt from scratch.

## Safe Triage (Read-Only First)
Check container health, persistent volumes, and available backups before making changes:

```bash
./scripts/lab.sh status
docker volume ls
ls -lh backups/
```

## Taking a Backup
Preview the paths with `--dry-run` if needed, then create a compressed SQL dump (gitignored, 7-day retention):

```bash
./scripts/backup-postgres.sh --dry-run
./scripts/backup-postgres.sh
```

Backups are saved to `backups/linkding-YYYYMMDD-HHMMSS.sql.gz`. Confirm the archive contains valid SQL without extracting it:

```bash
zcat backups/linkding-*.sql.gz | head -n 30
```

## Remediation Steps (Full Postgres Restore)
1. Stop the app stack and wipe the broken database volume:
   ```bash
   docker compose -f compose/app-stack/docker-compose.yml down -v
   ```
2. Start only Postgres so Linkding does not pre-create empty tables before the restore:
   ```bash
   docker compose -f compose/app-stack/docker-compose.yml up -d postgres
   docker ps --filter "name=homelab-postgres"
   ```
3. Wait until `homelab-postgres` reports `(healthy)`, then pipe the latest compressed dump into `psql` (use `-i` without `-t` when streaming stdin):
   ```bash
   zcat backups/<latest-file>.sql.gz | docker exec -i homelab-postgres psql -U linkding -d linkding
   ```
4. Bring up Linkding once the restore finishes:
   ```bash
   docker compose -f compose/app-stack/docker-compose.yml up -d
   ```

## Laptop-Level DR (WSL2 Backup Strategy)
Periodically copy `~/homelab/backups/` and `compose/app-stack/.env` to encrypted external or cloud storage. For full WSL2 host recovery, export the distro from Windows PowerShell:

```powershell
wsl --shutdown
wsl --export Ubuntu D:\backups\wsl-ubuntu-homelab.tar
```

Restore on a fresh Windows machine:

```powershell
wsl --import Ubuntu C:\WSL\Ubuntu D:\backups\wsl-ubuntu-homelab.tar
```

## Verify Recovery
Confirm the restored bookmark rows in Postgres and check the Linkding health endpoint:

```bash
docker exec -i homelab-postgres psql -U linkding -c "SELECT id, url FROM bookmarks_bookmark;"
curl -fsS http://linkding.localhost:8080/health
```

## Drill Record (2026-12-31)
- **Backup used:** `backups/linkding-20261231-142632.sql.gz` (7.8 KB)
- **Timeline:** Fresh `homelab-postgres` started at `22:33:34 UTC`, SQL restored, `homelab-linkding` started at `22:33:59 UTC` (25s container-to-container, ~45s end-to-end including `down -v` and verification).
- **Result:** Both bookmarks restored intact and `/health` returned `{"version": "1.47.0", "status": "healthy"}`.

## Escalation / Follow-Up
If a restore fails or data is missing, check `docker logs homelab-postgres` and open a postmortem using `postmortems/_template.md`.
