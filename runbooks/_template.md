# Runbook: <Alert or Problem Name>

- **Applies To:** <Service / Host / Stack>
- **Severity:** Warning / Critical
- **Last Verified:** YYYY-MM-DD

## Symptom
What alert fired or what behavior indicates this problem?

## Safe Triage (Read-Only First)
Run these read-only commands first to confirm the root cause before changing anything:

```bash
# Example: check disk, memory, container state, or logs
```

## Remediation Steps
1. Step one (explain what it changes and why it is safe).
2. Step two.

## Verify Recovery
Confirm the service is healthy and the alert has returned to `Inactive`:

```bash
# Exact verification command (curl, docker ps, df -h, etc.)
```

## Escalation / Follow-Up
If the problem recurs, open a postmortem using `postmortems/_template.md`.
