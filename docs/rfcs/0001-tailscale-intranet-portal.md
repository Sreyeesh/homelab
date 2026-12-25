# RFC-0001: Private Company-Style Intranet Portal via Tailscale

- **Status:** Proposed
- **Date:** 2026-12-24
- **Related ADR:** [ADR-0001: Use Dockerized Tailscale Serve for Remote Intranet Access](../adr/0001-tailscale-private-intranet.md)

---

## 1. Goal
Expose the local WSL2 homelab to an **iPad** (on local Wi-Fi or anywhere) using a private, HTTPS-encrypted, company-style intranet portal—**with zero router access and zero Windows Firewall holes**.

## 2. Architecture

```mermaid
flowchart LR
    iPad["iPad Safari<br/>Tailscale iOS App<br/>https://homelab.&lt;tailnet&gt;.ts.net"]
    Laptop["Windows Laptop<br/>http://127.0.0.1:8080"]

    subgraph ProxyNet["Docker Network: homelab-proxy"]
        TS["homelab-tailscale<br/>Tailscale Serve (:443 HTTPS)<br/>TS_USERSPACE=true"]
        Caddy["homelab-caddy<br/>Reverse Proxy + Intranet Portal (:80)<br/>Published locally: 127.0.0.1:8080"]
        Grafana["homelab-grafana<br/>Internal: 3000 (/grafana/)"]
        Prom["homelab-prometheus<br/>Internal: 9090 (/prometheus/)"]
    end

    subgraph ObsNet["Docker Network: homelab-observability"]
        NE["homelab-node-exporter<br/>Internal: 9100"]
        CA["homelab-cadvisor<br/>Internal: 8080"]
    end

    iPad -->|"WireGuard Encrypted HTTPS :443"| TS
    TS -->|"Private HTTP caddy:80"| Caddy
    Laptop -->|"Localhost HTTP :8080"| Caddy
    Caddy -->|"/ → Static Intranet HTML"| Caddy
    Caddy -->|"/grafana/* → grafana:3000"| Grafana
    Caddy -->|"/prometheus/* → prometheus:9090"| Prom
    Prom -->|"Scrape /metrics"| NE
    Prom -->|"Scrape /metrics"| CA
    Grafana -->|"PromQL"| Prom
```

### Security & Company-Grade Principles
- **Zero open LAN/WAN ports:** Only `homelab-caddy` binds to `127.0.0.1:8080` locally; Tailscale makes outbound WireGuard connections only.
- **Containerized boundary:** `homelab-tailscale` runs with `TS_USERSPACE=true` (no `NET_ADMIN`, no `privileged`) attached exclusively to `homelab-proxy`.
- **Automatic TLS:** Tailscale Serve provisions real Let's Encrypt HTTPS certificates (`*.ts.net`) privately for tailnet devices only (Funnel disabled).
- **No secrets in Git:** `TS_AUTHKEY` lives strictly in gitignored `compose/tailscale/.env`, with a safe `.env.example` committed.

---

## 3. Prerequisites (One-Time Setup)
1. Create a free personal account at [tailscale.com](https://tailscale.com) (GitHub or Google SSO).
2. In **Tailscale Admin Console → DNS**, enable **MagicDNS** and click **Enable HTTPS**.
3. In **Settings → Keys**, generate an **Auth Key** (optionally tagged `tag:homelab` for ACL isolation) and copy it into `compose/tailscale/.env`.
4. Install the free **Tailscale** app on the iPad and sign in with the same account.

---

## 4. Open Decisions Before Implementation
1. **Intranet Portal Title:** Brand name displayed on the homepage (e.g., *Sreyeesh Homelab Intranet* or a custom company name).
2. **Prometheus Exposure:** Link both Grafana and Prometheus on the intranet portal, or expose Grafana only (keeping Prometheus localhost-only).

---

## 5. Proposed Implementation Changes

### A. Tailscale Gateway (`compose/tailscale/`)
- **`compose/tailscale/docker-compose.yml` (NEW):** Official `tailscale/tailscale:latest` container (`hostname: homelab`, `TS_USERSPACE=true`, `TS_AUTHKEY=${TS_AUTHKEY:-}`, `TS_SERVE_CONFIG=/config/serve-config.json`, persistent `tailscale_state` volume, `mem_limit: 128m`, external `homelab-proxy` network).
- **`compose/tailscale/serve-config.json` (NEW):** Terminates HTTPS on `:443` for `${TS_CERT_DOMAIN}:443` and proxies `/` to `http://caddy:80`.
- **`compose/tailscale/.env.example` (NEW):** Safe template showing `TS_AUTHKEY=<your-tailscale-auth-key>`.

### B. Intranet Portal & Reverse Proxy (`compose/proxy/`)
- **`compose/proxy/intranet/index.html` (NEW):** Responsive, iPad-friendly dark-mode static HTML/CSS intranet homepage (zero external CDN requests) linking to `/grafana/`, `/prometheus/`, and upcoming Sprint 2 apps.
- **`compose/proxy/Caddyfile` (MODIFY):** Serve `/srv/intranet` at `/`, route `/grafana*` → `grafana:3000` and `/prometheus*` → `prometheus:9090`, and keep `grafana.localhost` / `prometheus.localhost` working via `302` redirects.
- **`compose/proxy/docker-compose.yml` (MODIFY):** Mount `./intranet:/srv/intranet:ro` and add `mem_limit: 128m`.

### C. Observability Subpath Support (`compose/observability/`)
- **`compose/observability/docker-compose.yml` (MODIFY):**
  - Grafana: `GF_SERVER_ROOT_URL=%(protocol)s://%(domain)s/grafana/`, `GF_SERVER_SERVE_FROM_SUB_PATH=true`, `GF_USERS_ALLOW_SIGN_UP=false`.
  - Prometheus: `--web.external-url=/prometheus/` and `--web.route-prefix=/prometheus/`.
- **`compose/observability/prometheus.yml` (MODIFY):** Add `metrics_path: /prometheus/metrics` to the `prometheus` self-scrape job.
- **`compose/observability/grafana/provisioning/datasources/datasource.yml` (MODIFY):** Update `url` to `http://prometheus:9090/prometheus`.

### D. Sprint & Tracking
- Open a dedicated GitHub Issue for implementation and link it in [SPRINTS.md](../../SPRINTS.md).

---

## 6. Verification Plan

### Automated
- `./scripts/validate-repo.sh` passes locally and in GitHub Actions CI across all 3 Compose stacks (`proxy`, `observability`, `tailscale`).
- `git check-ignore -v compose/tailscale/.env` confirms secrets cannot be committed.

### Manual
1. **Localhost:** `curl -i` checks on `/`, `/grafana/api/health`, `/prometheus/-/healthy`, and `/prometheus/api/v1/targets` (all 3 targets `up`).
2. **Tailscale:** `docker exec homelab-tailscale tailscale status` and `tailscale serve status` confirm active HTTPS proxy on `https://homelab.<tailnet>.ts.net`.
3. **iPad Safari:** Open `https://homelab.<tailnet>.ts.net/` with Tailscale connected; verify HTTPS padlock, Intranet Portal layout, and live Grafana query against Prometheus.
