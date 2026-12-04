# Active Task (`docs/task_on_hand.md`)

> Prune completed noise at every handoff. Keep only active state, open blockers, remaining steps, and next action.

- **Task:** Post-fork project bootstrap (initial template commit pending human L3 sign-off)
- **Status:** `Ready for Human Approval / Initial Commit`
- **Branch / Worktree:** `main` (switch to `.worktrees/<task>` after initial template commit)
- **Refs:** `docs/context.md`, `docs/specs.md`, `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md`

## Open Checkboxes

- [ ] Review and commit initial template baseline on `main` (human L3 approval)
- [ ] Enable commit template: `git config commit.template .gitmessage`
- [ ] Replace security contact placeholder in `SECURITY.md`
- [ ] Run `.agents/skills/discover-and-spec/SKILL.md` to fill `docs/context.md` and `docs/specs.md`
- [ ] Follow-up hardening (from L2 `[W-02]`): validate `$BaseRef`/`$BranchName` against leading `-` via `git check-ref-format --branch` in both `scripts/worktree.sh` and `scripts/worktree.ps1`

## Open Questions & Blockers

- Project domain, stack, and non-goals remain unassigned until post-fork discovery.

## Last Verification

- **L1:** Passed (`verify.ps1` + WSL2 `verify.sh` exit `0`, `0` markdownlint findings, `AGENTS.md` `40` L, `always_on` `5,093` B / `1,274` tok).
- **L2:** Passed (`auditor` subagent verdict `PASS`, `0` Blockers; `[W-01]` resolved, `[W-02]` `\A...\z` fixed in `worktree.ps1` & ref-flag hardening logged above).

## Next Concrete Step

Confirm Layer-3 approval and create the initial template commit, then isolate all future edits under `.worktrees/<task>`.
