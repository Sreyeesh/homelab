# ADR-0002: Protect `main` With GitHub Rulesets and Local Pre-Push Hooks

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
Previously, `main` on `Sreyeesh/homelab` had no branch protection or local guardrails, making it possible to accidentally push untested changes straight to `main` and bypass CI. In production engineering teams, `main` is strictly protected so every change flows through a feature branch, Pull Request, and automated CI check.

## Decision
Implement two-layer protection (defense in depth) around `main`:
1. **Remote (GitHub Repository Ruleset `protect-main`):**
   - Block direct pushes, force-pushes, and deletion of `main` for everyone (`bypass_actors: []`).
   - Require a Pull Request (`required_approving_review_count: 0` for solo operation; bump to `1+` when collaborating on a team).
   - Require the **`Validate Homelab Repo`** GitHub Actions check to pass (`strict_required_status_checks_policy: true`).
   - Enforce linear squash-only history and automatic deletion of merged feature branches.
2. **Local (`.githooks/pre-push` via `scripts/install-hooks.sh`):**
   - Immediately block accidental `git push origin main` on the developer machine.
   - Automatically run `./scripts/validate-repo.sh` before every push.
3. **PR Standards:** Add `.github/pull_request_template.md` and `.github/CODEOWNERS`.

## Consequences
### Positive
- Mirrors real workplace Git/CI discipline on every ticket.
- Catches Bash (`shellcheck`) and Docker Compose syntax errors locally *before* pushing and remotely *before* merging.
- Produces a clean, auditable, linear commit history on `main`.

### Tradeoffs
- Even small edits (like typo fixes) require creating a branch and opening a PR (~10 seconds via `gh pr create` + `gh pr merge`).
- Solo operation keeps `required_approving_review_count: 0` because GitHub does not allow self-approval of PRs.
