# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** CI immutable pinning, MIT Gitleaks OCI scan, Renovate & `engineering-playbooks` skill
- **Status:** `Ready for Layer-3 Human Merge Approval`
- **Branch / Worktree:** `fix/ci-gitleaks-and-playbooks` (`.worktrees/ci-gitleaks-and-playbooks`)
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `SEC-003`, `FR-001`, `NFR-001`), `docs/adr/0003-ci-immutable-pinning-mit-gitleaks-and-playbooks.md`

## Open Checkboxes

- [ ] Review Layer-3 summary and merge `fix/ci-gitleaks-and-playbooks` into `main` (then remove worktree via `worktree.ps1 remove ci-gitleaks-and-playbooks`)
- [ ] Verify first hosted CI runs on GitHub (`ubuntu-24.04`) and Codeberg (`codeberg-small`, Node 24 checkout compatibility)
- [ ] Enable Renovate app/bot (or add optional GitHub-only `.github/dependabot.yml`) for automated pin-update PRs
- [ ] Post-fork setup: enable `git config commit.template .gitmessage`, replace `SECURITY.md` contact, run `discover-and-spec`
- [ ] Follow-up hardening (from prior L2 `[W-02]`): validate `$BaseRef`/`$BranchName` against leading `-` via `git check-ref-format --branch` in `scripts/worktree.sh` and `scripts/worktree.ps1`

## Open Questions & Blockers

- None for this branch. Project domain/stack remain template placeholders until post-fork discovery.

## Last Verification

- **L1:** Passed (`verify.ps1` + WSL2 `verify.sh` exit `0`, PyYAML/JSON valid, Renovate Forgejo regex matched 2/2 pins, `AGENTS.md` `40` L, `always_on` `5,093` B / `1,274` tok, `engineering-playbooks/SKILL.md` `38` L).
- **L2:** Passed (`auditor` subagent verdict `PASS`, `0` Blockers, `0` license/secret violations; all 4 warnings `[W-01]`–`[W-04]` resolved).

## Next Concrete Step

Await Layer-3 human sign-off to merge `fix/ci-gitleaks-and-playbooks` into `main`, push, and clean up `.worktrees/ci-gitleaks-and-playbooks`.
