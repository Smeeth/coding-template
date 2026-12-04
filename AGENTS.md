# AGENTS.md — Universal Vibe-Coding Manual

Language-agnostic, dual-forge (GitHub + Codeberg), dual-OS (WSL2 + PowerShell 7+), `GPL-3.0-or-later` template preventing context loss, architecture drift, untested `main` edits, and leaks.

**Priority Order:** `Security > Performance > Usability` (higher tier always wins).

## Mandatory 6-Phase Loop

1. **Discover** — Clarify scope, bounds, and security before coding. Skill: `.agents/skills/discover-and-spec/SKILL.md`.
2. **Spec / ADR** — Record requirements in @docs/specs.md and @docs/prp/; log architectural choices in @docs/adr/. Skill: `.agents/skills/write-adr/SKILL.md`.
3. **Isolate** — Never develop on `main`; use `.worktrees/<task>`. Skill: `.agents/skills/worktree-task/SKILL.md`.
4. **Implement** — Code only after explicit plan approval; use atomic Conventional Commits; update checkboxes in @docs/task_on_hand.md.
5. **Verify (3-Layer Gate)** —
   - *L1:* Run OS-appropriate verify script + project tests.
   - *L2:* Independent fresh-context audit via `.agents/agents/auditor/agent.md`. Skill: `.agents/skills/audit-and-verify/SKILL.md`.
   - *L3:* Present evidence summary for human merge approval.
6. **Log / Handoff** — Prune @docs/task_on_hand.md; append `<= 3`-line entry to @docs/development_log.md. Skill: `.agents/skills/session-handoff/SKILL.md`.

## Shell Routing (Dual-OS)

Detect active runtime before invoking scripts:

- **Linux / WSL2 (`bash`):** `./scripts/verify.sh`, `./scripts/worktree.sh`
- **Windows PowerShell 7+ (`pwsh`):** `pwsh -File ./scripts/verify.ps1`, `pwsh -File ./scripts/worktree.ps1`

## On-Demand Pointers (`docs/`)

Load selectively on demand (never bulk-inline):

- @docs/context.md — Mission, scope, non-goals, stack, threat model.
- @docs/specs.md — Single Source of Truth (`FR-*`, `NFR-*`, `SEC-*`).
- @docs/task_on_hand.md — Active task, worktree, blockers, checkboxes.
- @docs/development_log.md — Append-only decision/progress log.
- @docs/adr/ — Sequential ADRs (@docs/adr/0000-template.md).
- @docs/prp/ — Task blueprints (@docs/prp/0000-template.md).

## Continuous Learning & Hard Stops

- Persist recurring corrections via `/learn` into `.agents/rules/` or `.agents/skills/`—never bloat `AGENTS.md`.
- **Stop immediately** on missing/conflicting specs, secret or license (`GPL-3.0-or-later`) violations, destructive Git/shell ops, or unresolved L1/L2 failures.
