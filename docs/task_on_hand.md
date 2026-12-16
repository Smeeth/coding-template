# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** Template v2 security hardening, `.gitignore`-aware performance, rule deduplication & Antigravity orchestration
- **Status:** `Ready for Layer-3 Human Merge Approval`
- **Branch / Worktree:** `feat/template-v2-hardening` (`.worktrees/template-v2-hardening`)
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `SEC-003`, `FR-001`, `NFR-001`, `NFR-003`), `docs/adr/0004-security-hooks-triage-and-antigravity-orchestration.md`

## Open Checkboxes

- [x] Harden `scripts/worktree.*`, `scripts/verify.*`, `.gitleaks.toml`, `.pre-commit-config.yaml`, CI workflows, `.agents/hooks.json` + `scripts/agent-guard.py`, and `auditor`
- [x] Add dual-OS self-tests (`tests/test_scripts.sh`, `tests/test_scripts.ps1`) and deduplicate rules with Tier 0/1/2 triage
- [x] Add `antigravity-orchestration` (incl. Claude `/swarm` protocol), `debugging` playbook, and `bootstrap-project` skills
- [x] Run L1 verification (`verify.ps1`, `verify.sh`, `test_scripts.ps1`, `test_scripts.sh`) and L2 fresh-context `auditor` (`0` Blockers, `[W-01]`–`[W-04]` resolved)
- [ ] Review Layer-3 summary and merge `feat/template-v2-hardening` into `main` (then remove `.worktrees/template-v2-hardening`)
- [ ] Post-fork setup: run `.agents/skills/bootstrap-project/SKILL.md` on downstream project repositories

## Open Questions & Blockers

- None. Note: WSL2 `git` cannot dereference Windows `C:/` `.git` worktree pointer files from inside `.worktrees/`; run `verify.sh` cleanly in GitHub/Forgejo CI or native WSL2 clones for tracked-file checks, while `test_scripts.sh` validates full Git + `worktree.sh` behavior in `/tmp`.

## Last Verification

- **L1:** Passed (`verify.ps1`, `verify.ps1 -GitleaksExternal`, `verify.sh` exit `0`; `test_scripts.ps1` `29/29`, `test_scripts.sh` `30/30`; `always_on=3,604 B`, `metadata=3,119 B`, `AGENTS.md=27 L`).
- **L2:** Passed (`auditor` subagent verdict `PASS`, `0` Blockers; `[W-01]`–`[W-04]` resolved).

## Next Concrete Step

Await Layer-3 human sign-off to merge `feat/template-v2-hardening` into `main` and remove `.worktrees/template-v2-hardening`.
