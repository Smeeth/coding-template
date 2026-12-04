# Universal Vibe-Coding Template

Language-agnostic, dual-forge (**GitHub + Codeberg/Forgejo**), dual-OS (**WSL2 Ubuntu + Windows PowerShell 7+**), **`GPL-3.0-or-later`** template engineered for the **Google Antigravity IDE**.

Prevents cross-session context loss, architecture drift, untested edits on `main`, secret leaks, and license conflicts.

## Priority Order & 6-Phase Loop

**Priority:** `Security > Performance > Usability`

```text
Discover -> Spec / ADR -> Isolate (Worktree) -> Implement -> Verify (3-Layer Gate) -> Log / Handoff
```

## Antigravity Structure (`.agents/` + `AGENTS.md`)

| Path | Trigger / Role | Purpose |
| :--- | :--- | :--- |
| `AGENTS.md` | `always_on` (no frontmatter, `<= 70` lines) | Mission, 6-phase loop, OS shell routing, `@path` pointers, `/learn` |
| `.agents/rules/core-workflow.md` | `always_on` | Discovery-first, plan approval, checkboxes, minimal scope |
| `.agents/rules/security-and-secrets.md` | `always_on` | Zero secrets, validation, least-privilege, 3-line SPDX header, `GPL-3.0-or-later` gate |
| `.agents/rules/documentation-sync.md` | `model_decision` | Sync `docs/`, prune `task_on_hand.md`, `<= 3`-line append-only log |
| `.agents/rules/git-and-worktrees.md` | `model_decision` | Protect `main`, isolated worktrees, Conventional Commits |
| `.agents/rules/verification-gate.md` | `model_decision` | Mandatory 3-layer gate (L1 scripts, L2 auditor, L3 human sign-off) |
| `.agents/rules/config-files.md` | `glob` (`*.yaml`, `*.json`, `*.toml`, `Dockerfile*`, ...) | `.yaml` preference, pinned versions (no `:latest`), non-root, zero secrets |
| `.agents/skills/*/SKILL.md` | Progressive (`<= 100` lines each) | `discover-and-spec`, `write-adr`, `worktree-task`, `audit-and-verify`, `session-handoff`, `engineering-playbooks` |
| `.agents/agents/auditor/agent.md` | Read-only subagent | Fresh-context L2 audit against specs, ADRs, security, and `GPL-3.0-or-later` |

> Use `/learn` to persist recurring lessons into `.agents/rules/` or `.agents/skills/` rather than expanding `AGENTS.md`.

## Living Documentation (`docs/`)

`docs/context.md` (mission/scope/threat model) | `docs/specs.md` (`SEC-*`/`FR-*`/`NFR-*` SoT) | `docs/task_on_hand.md` (pruned active state) | `docs/development_log.md` (append-only, `<= 3` lines/entry) | `docs/adr/` (ADRs) | `docs/prp/` (task PRPs).

## Dual-OS Scripts (Full Feature Parity)

| Operation | WSL2 / Ubuntu (`bash`) | Windows PowerShell 7+ (`pwsh`) |
| :--- | :--- | :--- |
| Layer-1 Verify | `./scripts/verify.sh` | `pwsh -File ./scripts/verify.ps1` |
| Create Worktree | `./scripts/worktree.sh create <task> [branch] [base]` | `pwsh -File ./scripts/worktree.ps1 create <task> [branch] [base]` |
| List / Status | `./scripts/worktree.sh list` / `status <task>` | `pwsh -File ./scripts/worktree.ps1 list` / `status <task>` |
| Remove Worktree | `./scripts/worktree.sh remove <task>` | `pwsh -File ./scripts/worktree.ps1 remove <task>` |

## Dual-Forge CI & Dual-Remote Git (Codeberg + GitHub)

- **CI (DRY & Immutable Pins):** `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` both run the MIT-licensed Gitleaks OCI image (pinned by version + `@sha256` digest), pin `actions/checkout` by immutable commit SHA (Node 24), and delegate verification to `./scripts/verify.sh`.
- **Automated Pin Updates:** `renovate.json` (`config:best-practices` + `pre-commit`) automates SHA, OCI digest, and hook updates across both GitHub and Codeberg (enable the Renovate app/bot, or add `.github/dependabot.yml` for GitHub-only updates).
- **Push to both Codeberg and GitHub:**

```sh
git remote add codeberg git@codeberg.org:<owner>/<repo>.git
git remote add github git@github.com:<owner>/<repo>.git
git remote set-url --add --push origin git@codeberg.org:<owner>/<repo>.git
git remote set-url --add --push origin git@github.com:<owner>/<repo>.git
git push origin main   # pushes to both Codeberg and GitHub
```

## Post-Fork Setup Checklist

1. Enable Conventional Commits template: `git config commit.template .gitmessage`
2. Optional pre-commit hooks: `pre-commit install`
3. Run Layer-1 verify (`./scripts/verify.sh` or `pwsh -File ./scripts/verify.ps1`).
4. Replace placeholder security contact in [SECURITY.md](./SECURITY.md).
5. Run `.agents/skills/discover-and-spec/SKILL.md` to fill `docs/context.md` and `docs/specs.md`, then log your stack ADR via `.agents/skills/write-adr/SKILL.md`.
6. Uncomment stack blocks in `.gitignore`, `.editorconfig`, `.env.example`, and hook project linters/tests into `scripts/verify.*`.
7. Start the first feature inside an isolated worktree.

## License

Licensed under **`GPL-3.0-or-later`**. See the canonical [LICENSE](./LICENSE) file for full terms. Source and script files carry the standard 3-line header with `SPDX-License-Identifier: GPL-3.0-or-later`. See [CONTRIBUTING.md](./CONTRIBUTING.md) and [SECURITY.md](./SECURITY.md).
