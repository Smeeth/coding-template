# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** None — Clean Template v2 Baseline
- **Status:** `Clean Template Baseline`
- **Branch / Worktree:** `main` (create `.worktrees/<task>` before editing)
- **Refs:** `USAGE.md`, `ANLEITUNG.md`, `docs/specs.md`, `docs/adr/0004-security-hooks-triage-and-antigravity-orchestration.md`

## Open Checkboxes

- [ ] Post-fork setup: run `.agents/skills/bootstrap-project/SKILL.md` on downstream project repositories (see `USAGE.md` / `ANLEITUNG.md`)
- [ ] Verify hosted Codeberg CI run (`codeberg-small`) when dual-forge remote is attached

## Open Questions & Blockers

- None.

## Last Verification

- **L1:** Passed (`verify.ps1`, `verify.sh` exit `0`; `test_scripts.ps1` `42/42`, `test_scripts.sh` `43/43`; `always_on=3,604 B`, `metadata=3,119 B`, `AGENTS.md=27 L`; `USAGE.md` <-> `ANLEITUNG.md` SHA-256 & structure parity verified).
- **L2:** Passed (`auditor` subagent verdict `PASS`, `0` Blockers, `0` Warnings).

## Next Concrete Step

Start new feature or post-fork project setup in an isolated worktree via `.agents/skills/bootstrap-project/SKILL.md` or `.agents/skills/worktree-task/SKILL.md`.
