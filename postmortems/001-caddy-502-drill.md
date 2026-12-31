# Postmortem: Caddy 502 Bad Gateway Break-Fix Drill

- **Date:** 2026-12-30
- **Severity:** Low (Planned Break-Fix Drill)
- **Duration:** ~10 minutes
- **Related Issue / PR:** #5 (`HL-05`)

## Summary
During a planned Sprint 2 break-fix drill, the upstream port for Linkding in `compose/proxy/Caddyfile` was intentionally changed from `9090` to `9999`. Requests to `http://linkding.localhost:8080/health` returned `HTTP/1.1 502 Bad Gateway` while `homelab-linkding` and `homelab-postgres` stayed healthy. Service was restored after isolating the port mismatch in Caddy logs and reverting the upstream port to `9090`.

## Timeline
- `14:27 PST` — Verified clean baseline after stack recovery (`HTTP/1.1 200 OK`, `{"version": "1.47.0", "status": "healthy"}`).
- `14:40 PST` — Injected fault by changing `reverse_proxy linkding:9090` to `reverse_proxy linkding:9999` in `compose/proxy/Caddyfile` and recreating `homelab-caddy`.
- `14:42 PST` — Reproduced user-facing error with `curl`; Caddy returned `HTTP/1.1 502 Bad Gateway` with header `Via: 1.1 Caddy`.
- `14:44 PST` — Checked container states with `./scripts/lab.sh status` (`homelab-linkding` remained `Up (healthy)` on `9090/tcp`), ruling out an app crash.
- `14:46 PST` — Inspected `docker logs --tail=20 homelab-caddy` and isolated `connect: connection refused` against upstream port `9999`.
- `14:49 PST` — Restored `reverse_proxy linkding:9090` in `compose/proxy/Caddyfile` and recreated `homelab-caddy`.
- `14:50 PST` — Confirmed recovery via `curl` (`HTTP/1.1 200 OK`, `{"version": "1.47.0", "status": "healthy"}`).

## Root Cause
`compose/proxy/Caddyfile` pointed `http://linkding.localhost` to `linkding:9999`, while the Linkding container listens on port `9090`. Caddy resolved the `linkding` container on the `homelab-proxy` Docker bridge network, attempted a TCP connection to port `9999`, received `connection refused`, and returned `502 Bad Gateway` to the client.

Operational note: because `Caddyfile` is mounted as a single-file bind mount and Neovim writes a new inode on save, `docker compose up -d --force-recreate` is required so the container mounts the updated file.

## Exact Commands Used

### Reproduce & Triage
```bash
curl -i -H "Host: linkding.localhost" http://127.0.0.1:8080/health
./scripts/lab.sh status
docker logs --tail=20 homelab-caddy
```

### Fix & Verify
```bash
nvim compose/proxy/Caddyfile
docker compose -f compose/proxy/docker-compose.yml up -d --force-recreate
curl -i -H "Host: linkding.localhost" http://127.0.0.1:8080/health
```

## Resolution
Reverted the upstream target in `compose/proxy/Caddyfile` from `linkding:9999` back to `linkding:9090`, recreated `homelab-caddy` to reload the file mount, and verified `HTTP/1.1 200 OK` on `/health`.

## Action Items (Prevention)
- [x] Immediate fix verified (`200 OK` on `http://127.0.0.1:8080/health` with `Host: linkding.localhost`).
- [ ] Add `caddy validate` and `caddy fmt` checks to `scripts/validate-repo.sh` and CI so proxy config errors are caught before merge.
- [ ] Add an automated HTTP smoke check (`curl -fsS`) after `./scripts/lab.sh up` to catch broken reverse-proxy routes immediately on startup.
- [ ] Add HTTP endpoint probing (e.g., Prometheus blackbox exporter) so `502` responses fire an alert instead of waiting for manual checks.
