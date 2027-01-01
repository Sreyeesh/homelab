# Postmortem: Container Out-of-Memory Crash (Exit Code 137) Drill

- **Date:** 2027-01-01
- **Severity:** Low (Planned Break-Fix Drill)
- **Duration:** ~10 minutes
- **Related Issue / PR:** #7 (`HL-07`)

## Summary
During a planned Sprint 2 break-fix drill, a throwaway `alpine` test container (`oom-test`) was given a 32 MB memory limit and told to write a 64 MB file into memory (`/dev/shm`). Linux stopped the container immediately with **Exit Code `137`** and **`OOMKilled=true`** ("OOM" = Out Of Memory), while leaving `docker logs oom-test` completely blank. We confirmed the cause in seconds with `docker inspect`, cleaned up the test container, reviewed our real homelab memory limits, and practiced scanning `homelab-caddy` logs with `scripts/log_triage.sh`.

## Timeline
- `14:13 PST` — Started throwaway container `oom-test` (`b7b76331abd3`) with a 32 MB memory cap attempting a 64 MB write to `/dev/shm`.
- `14:13 PST` — Checked `docker ps -a -f name=oom-test` and saw `Exited (137)` within 1 second; `docker logs oom-test` printed nothing.
- `14:14 PST` — Ran `docker inspect oom-test` and confirmed `Exit=137 OOM=true`.
- `14:15 PST` — Reviewed existing `mem_limit` caps in `compose/*/docker-compose.yml` (`128m` to `512m`) and removed `oom-test` with `docker rm`.
- `14:18 PST` — Exported `homelab-caddy` logs to `/tmp/caddy.log`, ran `./scripts/log_triage.sh /tmp/caddy.log` (`Lines: 15 | Errors/5xx: 15`, `1 127.0.0.1`), and removed `/tmp/caddy.log`.

## Root Cause
The container tried to use 64 MB of memory inside a 32 MB limit with extra overflow memory disabled (`--memory-swap 32m`). When a container hits its memory cap, Linux stops it immediately so it cannot slow down or crash the rest of the laptop. Because the process is stopped instantly (signal `9`), the app has no chance to print an error message to its logs, and Docker records Exit Code `137` (`128 + 9`) with `OOMKilled=true`.

## How to Diagnose Next Time (Exact Commands)

### 1. Trigger and Spot an Out-of-Memory Crash
```bash
CMD="dd if=/dev/zero of=/dev/shm/f bs=1M count=64"
docker run --name oom-test -m 32m --memory-swap 32m alpine sh -c "$CMD"
docker ps -a -f name=oom-test
docker logs oom-test
```
*Note: Alpine's `dd` requires uppercase `1M` (lowercase `1m` fails as an invalid number).*

### 2. Confirm `OOMKilled=true` and Clean Up
```bash
docker inspect oom-test -f 'Exit={{.State.ExitCode}} OOM={{.State.OOMKilled}}'
grep -n mem_limit compose/*/docker-compose.yml
docker rm oom-test
```
*Key takeaway: Empty app logs + `Exit=137` + `OOM=true` means the app ran out of memory.*

### 3. Scan Container Logs From the Terminal
```bash
./scripts/log_triage.sh --dry-run /tmp/caddy.log
docker logs homelab-caddy > /tmp/caddy.log 2>&1
./scripts/log_triage.sh /tmp/caddy.log
rm -f /tmp/caddy.log
```

## Resolution
Confirmed the Out-of-Memory crash with `docker inspect` instead of wasting time on empty container logs, then removed the throwaway `oom-test` container. For real services, the fix is to check memory graphs in Grafana, look for memory leaks, or raise `mem_limit` in `docker-compose.yml` (as previously done for Grafana from `256m` to `512m` in `HL-03`).

## Action Items (Prevention)
- [x] Practiced confirming `Exit=137` and `OOM=true` with `docker inspect`.
- [x] Confirmed per-container `mem_limit` caps (`128m`–`512m`) are set on app and observability services.
- [x] Verified `scripts/log_triage.sh` on real `homelab-caddy` logs.
- [ ] Tighten the `5[0-9]{2}` regex in `scripts/log_triage.sh` (right now it also matches 3-digit numbers inside Caddy JSON timestamps, causing false positives).
- [ ] Connect Prometheus Alertmanager to Slack so `ContainerHighMemoryUsage` warns before a container hits 100% memory.
