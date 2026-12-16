# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** Fix Gitleaks CI false positive, enforce `USAGE.md` <-> `ANLEITUNG.md` parity, and add read-only `scripts/check-ci.py`
- **Status:** `Verifying L1 + L2 Before Pre-Approved Merge & Push`
- **Branch / Worktree:** `feat/ci-and-guide-parity` (`.worktrees/ci-and-guide-parity`)
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `FR-001`), `.gitleaks.toml`, `scripts/check-ci.py`, `scripts/verify.*`

## Open Checkboxes

- [x] Allowlist `GPL-3.0-or-later` SPDX false positive in `.gitleaks.toml`
- [x] Add `USAGE.md` <-> `ANLEITUNG.md` SHA-256 + structural parity gate to `scripts/verify.*`, rules, and `auditor`
- [x] Add read-only `scripts/check-ci.py` and harden `scripts/agent-guard.py`
- [x] Add self-tests and sync `USAGE.md`, `ANLEITUNG.md`, `docs/specs.md`, `README.md`, `CHANGELOG.md`, `docs/development_log.md`
- [ ] Run L1 (`verify.ps1`, `verify.sh`, `test_scripts.ps1`, `test_scripts.sh`) and L2 fresh-context `auditor`, then merge/push and verify live GitHub Actions

## Open Questions & Blockers

- None.

## Last Verification

- Pending L1 + L2 verification on committed worktree tree.

## Next Concrete Step

Normalize EOLs, create atomic commits, run L1 + L2 verification, merge into `main`, push, and verify live CI via `scripts/check-ci.py`.
