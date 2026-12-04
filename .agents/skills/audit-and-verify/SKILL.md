---
name: audit-and-verify
description: >-
  Executes the 3-layer verification gate: OS-routed verify script (L1),
  fresh-context auditor review against specs, ADRs, security, and GPL-3.0-or-later
  compatibility (L2), and human approval summary (L3). Activate before commits,
  merges, or completion. Do not use for early brainstorming before implementation.
---

# Audit & Verify (3-Layer Gate)

Verify every change across all three layers before merge or handoff.

## Dual-OS Shell Routing

- **Linux / WSL2 (`bash`):** `./scripts/verify.sh`
- **Windows PowerShell 7+ (`pwsh`):** `pwsh -File ./scripts/verify.ps1`

## Steps

### Layer 1 — Deterministic Checks

1. Run the OS-appropriate verify script plus all project test/lint suites.
2. Inspect real exit code and output. On non-zero exit, fix and re-run Layer 1 cleanly.

### Layer 2 — Independent Fresh-Context Audit

1. Gather scope: `git status --short` and full diff (`git diff` or `git diff main...HEAD`).
2. Invoke `.agents/agents/auditor/agent.md` with fresh context, passing:
   - Diff / changed file paths and L1 results
   - Relevant `docs/specs.md` IDs, active PRP (`docs/prp/`), and active `docs/adr/`
   - License inventory for any added dependency, snippet, or asset (`GPL-3.0-or-later` check; proprietary, SSPL, and `GPL-2.0-only` = **Blocker**)
3. Fallback (if subagent unavailable): apply [references/audit-rubric.md](./references/audit-rubric.md) strictly.
4. Fix every **Blocker** and re-run L1 + L2. Fix or explicitly justify **Warnings**.

### Layer 3 — Human Approval Summary

Present a compact decision brief: changed files, exact L1 commands + exit codes, L2 verdict (`0` blockers), license check status, `docs/` sync status, and rollback/risk notes.

## Exit Criteria

- [ ] L1 verify script and tests exited `0`.
- [ ] L2 auditor returned `0` open Blockers (including zero license/secret violations).
- [ ] Human approval received before merging to `main`.
