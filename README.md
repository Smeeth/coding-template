# Universal Vibe-Coding Template

Language-agnostic, dual-forge (**GitHub + Codeberg/Forgejo**), dual-OS (**WSL2 Ubuntu + Windows PowerShell 7+**), **`GPL-3.0-or-later`** template engineered for the **Google Antigravity IDE**.

Prevents cross-session context loss, architecture drift, untested edits on `main`, secret leaks, and license conflicts while enforcing deterministic hooks, hard token budgets, and multi-agent orchestration.

> **Guides:** [English Usage Guide (`USAGE.md`)](./USAGE.md) | [Deutsche Anleitung (`ANLEITUNG.md`)](./ANLEITUNG.md)

## Priority Order & Risk-Tiered Loop

**Priority:** `Security > Performance > Usability`

- **Tier 0** (trivial typo/comment/docs polish): L1 `scripts/verify.*` only.
- **Tier 1** (standard feature/local bugfix): Plan -> Worktree -> Implement -> L1 + L2 + L3.
- **Tier 2** (security, auth, architecture, dependencies, CI, large builds): Full 6-phase loop + `antigravity-orchestration` (`/swarm` + Claude Cross-Model L2 Audit, `/boost`, `/teamwork`, `/grill-me`, `/goal`, `run_workflow`).

```text
Discover -> Spec / ADR -> Isolate (Worktree) -> Implement -> Verify (3-Layer Gate) -> Log / Handoff
```

## Antigravity Structure (`.agents/` + `AGENTS.md`)

| Path | Trigger / Role | Purpose |
| :--- | :--- | :--- |
| `AGENTS.md` | `always_on` (`<= 70` L, no frontmatter) | Mission, Tier 0/1/2 triage, 6-phase loop, OS routing, `@docs/` pointers |
| `.agents/rules/core-workflow.md` | `always_on` | Triage-aware discovery, approval gate, checkboxes, minimal scope |
| `.agents/rules/security-and-secrets.md` | `always_on` | Zero secrets, validation, least-privilege, SPDX headers, `GPL-3.0-or-later` gate |
| `.agents/rules/documentation-sync.md` | `model_decision` | Sync invariants for `docs/` (`task_on_hand.md`, `development_log.md`) |
| `.agents/rules/git-and-worktrees.md` | `model_decision` | Worktree isolation, branch naming, atomic Conventional Commits |
| `.agents/rules/verification-gate.md` | `model_decision` | Risk-tiered L1/L2/L3 verification invariants |
| `.agents/rules/config-files.md` | `glob` (`**/*.yaml`, `**/*.json`, `**/*.toml`, `Dockerfile*`, ...) | Formatting, SHA/digest pinning (no `:latest`), non-root, zero secrets |
| `.agents/hooks.json` | Deterministic `PreToolUse` (`scripts/agent-guard.py`) | Denies `rm -rf`/`git push --force`/`.env` access; asks on direct `main` commits |
| `.agents/skills/*/SKILL.md` | Progressive (`<= 100` lines each) | `discover-and-spec`, `write-adr`, `worktree-task`, `audit-and-verify`, `session-handoff`, `engineering-playbooks` (incl. `debugging`), `antigravity-orchestration`, `bootstrap-project` |
| `.agents/agents/auditor/agent.md` | Read-only subagent (`read_file`, `grep_search`, `find_by_name`) | Fresh-context L2 audit against specs, ADRs, security, and `GPL-3.0-or-later` |

> Token budgets (`always_on <= 6,000` B, metadata `<= 4,500` B) are enforced automatically by `scripts/verify.*`. Use `/learn` to persist lessons into `.agents/rules/` or `.agents/skills/`.

## Living Documentation (`docs/`)

`docs/context.md` (mission/scope/threat model) | `docs/specs.md` (`SEC-*`/`FR-*`/`NFR-*` SoT) | `docs/task_on_hand.md` (pruned active state) | `docs/development_log.md` (append-only, `<= 3` lines/entry) | `docs/adr/` (ADRs) | `docs/prp/` (task PRPs).

## Dual-OS Scripts & Self-Tests (Full Feature Parity)

| Operation | WSL2 / Ubuntu (`bash`) | Windows PowerShell 7+ (`pwsh`) |
| :--- | :--- | :--- |
| Layer-1 Verify | `./scripts/verify.sh [--strict] [--gitleaks-external]` | `pwsh -File ./scripts/verify.ps1 [-Strict] [-GitleaksExternal]` |
| Script Self-Tests | `./tests/test_scripts.sh` | `pwsh -File ./tests/test_scripts.ps1` |
| Create Worktree | `./scripts/worktree.sh create <task> [branch] [base]` | `pwsh -File ./scripts/worktree.ps1 create <task> [branch] [base]` |
| List / Status | `./scripts/worktree.sh list` / `status <task>` | `pwsh -File ./scripts/worktree.ps1 list` / `status <task>` |
| Remove Worktree | `./scripts/worktree.sh remove <task>` | `pwsh -File ./scripts/worktree.ps1 remove <task>` |
| Inspect GitHub CI | `python3 ./scripts/check-ci.py --limit 3 --logs` | `python ./scripts/check-ci.py --limit 3 --logs` |

## Dual-Forge CI & Dual-Remote Git (Codeberg + GitHub)

- **CI (DRY & Immutable Pins):** `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` both run the MIT-licensed Gitleaks OCI image (pinned by version + `@sha256` digest), SHA-pinned `actions/checkout` (Node 24), `./scripts/verify.sh`, and `./tests/test_scripts.sh`.
- **Automated Pin Updates:** `renovate.json` (`config:best-practices` + `pre-commit` + Forgejo regex manager) automates SHA, OCI digest, and hook updates across both GitHub and Codeberg.
- **Push to both Codeberg and GitHub:**

```sh
git remote add codeberg git@codeberg.org:<owner>/<repo>.git
git remote add github git@github.com:<owner>/<repo>.git
git remote set-url --add --push origin git@codeberg.org:<owner>/<repo>.git
git remote set-url --add --push origin git@github.com:<owner>/<repo>.git
git push origin main   # pushes to both Codeberg and GitHub
```

## Post-Fork Setup

Run `.agents/skills/bootstrap-project/SKILL.md` (or follow manually):

1. Enable Conventional Commits (`git config commit.template .gitmessage`) and optional `pre-commit install`.
2. Replace placeholder contact in [SECURITY.md](./SECURITY.md).
3. Run `.agents/skills/discover-and-spec/SKILL.md` + `.agents/skills/write-adr/SKILL.md` to fill `docs/context.md`, `docs/specs.md`, and stack ADR.
4. Uncomment stack blocks in `.gitignore`, `.editorconfig`, `.env.example`, and hook project linters/tests/license checks into `scripts/verify.*`.
5. Verify baseline (`scripts/verify.*` and `tests/test_scripts.*` exit `0`).

## License

Licensed under **`GPL-3.0-or-later`**. See the canonical [LICENSE](./LICENSE) file for full terms. Source and script files carry the standard 3-line header with `SPDX-License-Identifier: GPL-3.0-or-later`. See [CONTRIBUTING.md](./CONTRIBUTING.md) and [SECURITY.md](./SECURITY.md).
