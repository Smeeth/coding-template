# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** Author English usage guide (`USAGE.md`) and German translation (`ANLEITUNG.md`)
- **Status:** `Ready for Layer-3 Human Merge Approval`
- **Branch / Worktree:** `docs/usage-and-anleitung` (`.worktrees/usage-guides`)
- **Refs:** `USAGE.md`, `ANLEITUNG.md`, `README.md`, `docs/specs.md` (`NFR-001`, `NFR-003`)

## Open Checkboxes

- [x] Author comprehensive English guide (`USAGE.md`) and idiomatic German translation (`ANLEITUNG.md`)
- [x] Link both guides in `README.md` and sync `docs/development_log.md`
- [x] Run L1 (`verify.ps1`, `verify.sh`, relative link check) and L2 fresh-context `auditor` (`PASS`, `0` Blockers, `0` Warnings)
- [ ] Merge `docs/usage-and-anleitung` into `main` after human approval (then remove `.worktrees/usage-guides`)

## Open Questions & Blockers

- None.

## Last Verification

- **L1:** Passed (`verify.ps1`, `verify.sh` exit `0`; `always_on=3,604 B`, `metadata=3,119 B`, `AGENTS.md=27 L`; relative links verified).
- **L2:** Passed (`auditor` subagent verdict `PASS`, `0` Blockers, `0` Warnings; notes `[N-01]`/`[N-02]` applied).

## Next Concrete Step

Await Layer-3 human sign-off to merge `docs/usage-and-anleitung` into `main`, push, and remove `.worktrees/usage-guides`.
