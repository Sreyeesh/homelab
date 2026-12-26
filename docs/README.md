# Engineering Docs

Central documentation index for the homelab infrastructure repository, organized using standard startup engineering conventions:

| Folder | Purpose | When to Write One |
| :--- | :--- | :--- |
| [rfcs/](rfcs/) | **RFCs (Design Specs)** — Detailed implementation plans reviewed *before* building | Before adding a new stack, network boundary, or major infra change |
| [adr/](adr/) | **ADRs (Architecture Decision Records)** — Short 1-page record of *why* we chose X over Y | Whenever you make a durable tech or architecture choice |
| [../runbooks/](../runbooks/) | **Runbooks** — Step-by-step safe remediation guides for live alerts | For every alert or repeatable operational task |
| [../postmortems/](../postmortems/) | **Postmortems** — Blameless incident reviews & prevention items | After any outage, break-fix drill, or unexpected failure |
| [../SPRINTS.md](../SPRINTS.md) | **Sprint Board** — Current milestone roadmap and ticket status | Updated as tickets move to done |

---

## Active RFCs (Design Specs)
- [RFC-0001: Private Company-Style Intranet Portal via Tailscale](rfcs/0001-tailscale-intranet-portal.md) — `Proposed`
- [RFC-0002: On-Demand Laptop Homelab Lifecycle Operations](rfcs/0002-laptop-lifecycle-operations.md) — `Implemented`

## Architecture Decision Records (ADRs)
- [ADR-0001: Use Dockerized Tailscale Serve for Remote Intranet Access](adr/0001-tailscale-private-intranet.md) — `Proposed`
- [ADR-0002: Protect `main` With GitHub Rulesets and Local Pre-Push Hooks](adr/0002-protect-main-branch-workflow.md) — `Accepted`
- [ADR-0003: On-Demand Laptop Homelab Operations & 24/7 Upgrade Path](adr/0003-on-demand-laptop-operations.md) — `Accepted`
