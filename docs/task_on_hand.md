# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** Author English usage guide (`USAGE.md`) and German translation (`ANLEITUNG.md`)
- **Status:** `Ready for Layer-2 Audit & Layer-3 Human Merge Approval`
- **Branch / Worktree:** `docs/usage-and-anleitung` (`.worktrees/usage-guides`)
- **Refs:** `USAGE.md`, `ANLEITUNG.md`, `README.md`, `docs/specs.md` (`NFR-001`, `NFR-003`)

## Open Checkboxes

- [x] Author comprehensive English guide (`USAGE.md`) and idiomatic German translation (`ANLEITUNG.md`)
- [x] Link both guides in `README.md` and sync `docs/development_log.md`
- [ ] Run L1 (`verify.ps1`, `verify.sh`, relative link check) and L2 fresh-context `auditor`
- [ ] Merge `docs/usage-and-anleitung` into `main` after human approval (then remove `.worktrees/usage-guides`)

## Open Questions & Blockers

- None.

## Last Verification

- Pending final post-commit L1 + L2 gate run.

## Next Concrete Step

Commit atomic documentation changes in `.worktrees/usage-guides`, run L1 + L2 verification, and await Layer-3 merge sign-off.
