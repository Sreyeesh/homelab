# ADR-0001: Use Dockerized Tailscale Serve for Remote Intranet Access

- **Status:** Proposed
- **Date:** 2026-12-24
- **Related RFC:** [RFC-0001: Private Company-Style Intranet Portal via Tailscale](../rfcs/0001-tailscale-intranet-portal.md)

## Context
We want to view internal homelab observability dashboards (Grafana, and optionally Prometheus) and future self-hosted services from an iPad on local Wi-Fi or remotely, following real company security practices.

**Constraints:**
- No administrative access to the home router (no port-forwarding, no custom DHCP reservations, no router-level DNS).
- Services run inside Docker on WSL2 (Windows host).
- Internal tooling must never be exposed unauthenticated to the public internet or unencrypted over shared Wi-Fi.

## Decision
Run **Tailscale** as a dedicated, unprivileged Docker container (`compose/tailscale/`, `TS_USERSPACE=true`) attached **only** to the `homelab-proxy` Docker network, using **Tailscale Serve** (`TS_SERVE_CONFIG`) to terminate private HTTPS (`:443`) and forward traffic to `homelab-caddy`.

## Alternatives Considered

| Option | Why Not Chosen |
| :--- | :--- |
| **Plain Wi-Fi LAN (`0.0.0.0:8080` + Windows Firewall)** | Unencrypted HTTP over Wi-Fi, requires Windows Firewall holes, breaks when DHCP changes the laptop IP, and offers no device authentication. |
| **Traditional VPN (Plain WireGuard / OpenVPN)** | Requires router port-forwarding (e.g., UDP `51820`) or paying for a cloud VPS relay. |
| **Cloudflare Tunnel + Zero Trust Access** | Strong enterprise ZTNA option, but requires purchasing and managing a custom domain on Cloudflare. |
| **NetBird / ZeroTier** | Both work without router access, but lack Tailscale Serve's built-in automatic Let's Encrypt HTTPS termination (`*.ts.net`). |

## Consequences
### Positive
- Zero router configuration and zero Windows Firewall ports opened.
- Automatic, valid Let's Encrypt HTTPS certificates on iPad Safari (`https://homelab.<tailnet>.ts.net`).
- Least-privilege boundary: the iPad reaches only `homelab-caddy` on `homelab-proxy`, not the host OS or backend exporters.
- Works identically on home Wi-Fi, coffee-shop Wi-Fi, and cellular.
- Supports company-grade ACL policy-as-code (`tag:homelab`).

### Tradeoffs
- Requires a free Tailscale account and the Tailscale iOS app on the iPad.
- Relies on Tailscale's managed coordination control plane (while data traffic remains end-to-end WireGuard encrypted).
- Services served behind one shared HTTPS hostname use URL subpaths (`/grafana/`, `/prometheus/`).
