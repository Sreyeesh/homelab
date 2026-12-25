# Homelab Milestone 1 Sprint Board

Tracking Milestone 1 (`HL-01` → `HL-15`) across 4 weekly sprints on [`Sreyeesh/homelab`](https://github.com/Sreyeesh/homelab/issues).

## Workflow Rules
1. Never push changes directly to `main`—always work on a ticket branch (`chore/HL-XX-...` or `feat/HL-XX-...`).
2. Run `./scripts/validate-repo.sh` locally before pushing.
3. Open a Pull Request, wait for GitHub Actions CI to pass, and squash-merge.

---

## Sprint 1: CI Foundation & Laptop Observability (Dec 23–27)
- [x] [#1](https://github.com/Sreyeesh/homelab/issues/1) **HL-01:** Set up workplace PR workflow, templates & starter CI
- [x] [#2](https://github.com/Sreyeesh/homelab/issues/2) **HL-02:** Set up Caddy reverse proxy + local laptop observability stack (disk, RAM, CPU, Docker)
- [ ] [#3](https://github.com/Sreyeesh/homelab/issues/3) **HL-03:** Add laptop disk/RAM alerts, Grafana dashboard-as-code & Disk-Full Runbook

## Sprint 2: Stateful Services, Log Hygiene & DR (Dec 28–Jan 3)
- [ ] [#4](https://github.com/Sreyeesh/homelab/issues/4) **HL-04:** Deploy self-hosted app stack with isolated Postgres, mem limits & Docker log rotation
- [ ] [#5](https://github.com/Sreyeesh/homelab/issues/5) **HL-05:** Break-fix drill — diagnose Caddy 502 Bad Gateway & write blameless postmortem
- [ ] [#6](https://github.com/Sreyeesh/homelab/issues/6) **HL-06:** Automated Postgres backup script, laptop DR runbook & timed restore drill (measure RTO)
- [ ] [#7](https://github.com/Sreyeesh/homelab/issues/7) **HL-07:** Break-fix drill — trigger & triage an OOMKill (ExitCode 137) + log triage

## Sprint 3: Ansible Automation & Beginner OpenTofu (Jan 4–10)
- [ ] [#8](https://github.com/Sreyeesh/homelab/issues/8) **HL-08:** Stand up 2-node Docker SSH lab & run idempotent Ansible baseline playbook
- [ ] [#9](https://github.com/Sreyeesh/homelab/issues/9) **HL-09:** Build a laptop-as-infrastructure Ansible hygiene playbook with `--check` dry-run
- [ ] [#10](https://github.com/Sreyeesh/homelab/issues/10) **HL-10:** OpenTofu 101 — beginner guided intro to IaC (init, plan, apply, state, destroy)
- [ ] [#11](https://github.com/Sreyeesh/homelab/issues/11) **HL-11:** OpenTofu drift detection drill & real-world infra use case

## Sprint 4: Full CI Gates, Game Day & M1 Sign-Off (Jan 11–17)
- [ ] [#12](https://github.com/Sreyeesh/homelab/issues/12) **HL-12:** Upgrade CI to gate all 4 tools & test catching an intentional bug in a PR
- [ ] [#13](https://github.com/Sreyeesh/homelab/issues/13) **HL-13:** Incident Game Day — live triage of 2 unscripted faults using your own dashboards & runbooks
- [ ] [#14](https://github.com/Sreyeesh/homelab/issues/14) **HL-14:** Portfolio polish — architecture README, Makefile, ADR & 1 Proof-of-Work write-up
- [ ] [#15](https://github.com/Sreyeesh/homelab/issues/15) **HL-15:** Milestone 1 Graduation Review — unlock Sprint 5 (Kubernetes on k3d)
