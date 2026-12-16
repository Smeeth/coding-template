# Project Usage Guide (`USAGE.md`)

> [Deutsche Anleitung: ANLEITUNG.md](./ANLEITUNG.md) | [Template Overview: README.md](./README.md)

This guide explains step by step how to turn this template into a real software project and how to work with it day to day in **Google Antigravity IDE**, **WSL2 Ubuntu**, **Windows PowerShell 7+**, **GitHub**, and **Codeberg / Forgejo**.

Every rule, script, and workflow in this repository enforces one strict priority hierarchy:

**`Security > Performance > Usability`**

---

## 1. Starting a New Project from This Template

### 1.1 Create and Clone Your Project Repository

1. On **GitHub** (click **Use this template**) or **Codeberg** (fork/mirror or push as a new repository), create your downstream repository.
2. Clone it locally and enter the project directory:

```sh
git clone git@github.com:<owner>/<your-project>.git
cd <your-project>
```

### 1.2 Optional: Configure Dual-Forge Push (Codeberg + GitHub)

If you host mirrors on both Codeberg and GitHub, configure `origin` to push to both remotes at once:

```sh
git remote add codeberg git@codeberg.org:<owner>/<your-project>.git
git remote add github git@github.com:<owner>/<your-project>.git
git remote set-url --add --push origin git@codeberg.org:<owner>/<your-project>.git
git remote set-url --add --push origin git@github.com:<owner>/<your-project>.git
git push origin main
```

If you only use one forge, simply remove the unused workflow directory (`.forgejo/workflows/` or `.github/workflows/`) during project bootstrap.

### 1.3 Enable Local Git Hygiene

Configure the Conventional Commits message template and optional pre-commit hooks:

```sh
git config commit.template .gitmessage
# Optional (if pre-commit is installed):
pre-commit install
```

Verify your baseline immediately before customizing anything:

- **Windows PowerShell 7+:** `pwsh -NoProfile -File ./scripts/verify.ps1` and `pwsh -NoProfile -File ./tests/test_scripts.ps1`
- **Linux / WSL2 (`bash`):** `./scripts/verify.sh` and `./tests/test_scripts.sh`

---

## 2. First-Time Project Bootstrap (Automated vs. Manual)

### 2.1 Recommended: Bootstrap with Antigravity (`bootstrap-project`)

Open the cloned project in **Google Antigravity** (using **Gemini 4 Neon** or **Orchestrator (Gemini 4 Neon)**) and paste this starter prompt:

```text
Run .agents/skills/bootstrap-project/SKILL.md to initialize this forked template for my new project.
Ask me the bundled setup questions first, then update docs/, dotfiles, and scripts/verify.* cleanly inside an isolated worktree.
```

The agent will walk you through one bundled set of questions (project mission, non-goals, language/framework stack, license confirmation, target forges/OSes), then:

1. Populate [docs/context.md](./docs/context.md) and [docs/specs.md](./docs/specs.md) (`SEC-*`, `FR-*`, `NFR-*`).
2. Record your initial stack Architecture Decision Record in [docs/adr/](./docs/adr/).
3. Reset [docs/task_on_hand.md](./docs/task_on_hand.md) and add a clean `## Project Initialization` boundary at the end of [docs/development_log.md](./docs/development_log.md) without altering template history.
4. Wire your project's linters, tests, and security/license scanners into `scripts/verify.sh`, `scripts/verify.ps1`, and CI.

### 2.2 Manual Bootstrap Checklist

If you prefer configuring the repository manually, complete these steps:

1. **Fill Core Docs:**
   - Replace placeholders in [docs/context.md](./docs/context.md) (mission, non-goals, stack, threat boundaries).
   - Add your initial `FR-*` / `NFR-*` / `SEC-*` requirements in [docs/specs.md](./docs/specs.md).
   - Create `docs/adr/0005-<stack>.md` (copy [docs/adr/0000-template.md](./docs/adr/0000-template.md)) recording your language/framework choices and `>= 2` rejected alternatives.
2. **Update Security Contact:**
   - Replace the placeholder contact in [SECURITY.md](./SECURITY.md).
3. **Enable Stack Dotfiles:**
   - Uncomment your language blocks in [.gitignore](./.gitignore) (e.g., `node_modules/`, `.venv/`, `target/`), [.editorconfig](./.editorconfig) (e.g., 4-space indent for Python/Rust/C#), and [.env.example](./.env.example).
   - Copy [.env.example](./.env.example) to local `.env` if needed (`.env` is gitignored and blocked from agent access—never commit it).
4. **Hook Real Project Checks into `scripts/verify.*`:**
   - Edit `run_project_linters`, `run_project_tests`, and `run_project_security_checks` in [scripts/verify.sh](./scripts/verify.sh) and their PowerShell counterparts (`Invoke-ProjectLinters`, `Invoke-ProjectTests`, `Invoke-ProjectSecurityChecks`) in [scripts/verify.ps1](./scripts/verify.ps1).
   - Typical additions: `ruff check .` / `pytest`, `eslint .` / `npm test`, `go test ./...`, `cargo test`, plus `reuse lint`, `osv-scanner .`, `trivy fs .`, or `cargo deny check licenses`.
5. **Mirror Runtime Setup in CI:**
   - Add SHA-pinned setup actions in [.github/workflows/ci.yaml](./.github/workflows/ci.yaml) and [.forgejo/workflows/ci.yaml](./.forgejo/workflows/ci.yaml) (never use `:latest`, `-latest`, or floating `@main` refs).
   - Enable the Renovate app/bot so [renovate.json](./renovate.json) opens PRs for SHA, OCI digest, and pre-commit updates.

### 2.3 Changing the Default License (`GPL-3.0-or-later`)

This template ships under **`GPL-3.0-or-later`** ([LICENSE](./LICENSE)) and enforces it automatically. If your downstream project uses a different license (for example `MIT` or `Apache-2.0`):

1. Document the license change in a new ADR in [docs/adr/](./docs/adr/).
2. Replace [LICENSE](./LICENSE) with the new license text.
3. Update the expected `LICENSE` SHA-256 hash and 3-line SPDX header check (`# SPDX-License-Identifier: ...`) in [scripts/verify.sh](./scripts/verify.sh) and [scripts/verify.ps1](./scripts/verify.ps1).
4. Update `SEC-003` in [docs/specs.md](./docs/specs.md), rule #4/#5 in [.agents/rules/security-and-secrets.md](./.agents/rules/security-and-secrets.md), [CONTRIBUTING.md](./CONTRIBUTING.md), and [.agents/agents/auditor/agent.md](./.agents/agents/auditor/agent.md).

---

## 3. Daily Development Workflow (Risk Tiers & 6-Phase Loop)

### 3.1 Classify Every Task by Risk Tier First

To prevent process fatigue on tiny edits while keeping strict rigor on high-risk work, [AGENTS.md](./AGENTS.md) defines three tiers:

| Tier | Typical Changes | Required Process |
| :--- | :--- | :--- |
| **Tier 0** | Trivial typo, comment, or small docs polish with zero behavioral or security impact | Run L1 `scripts/verify.*` (exit `0`). No PRP or L2 `auditor` required. |
| **Tier 1** | Standard feature, localized refactor, or non-security bugfix | Concise plan + user approval -> isolated worktree -> atomic commits -> L1 + L2 `auditor` + L3 approval. |
| **Tier 2** | Security, auth, input validation, architecture, new dependencies, CI/infra, or large multi-module work | Full 6-phase loop (Discovery, Spec/PRP, ADR, Worktree, Plan Approval, L1 + L2 + L3, Handoff) + `.agents/skills/antigravity-orchestration/SKILL.md`. |

### 3.2 The 6-Phase Loop (Tier 1 & Tier 2)

1. **Discover:** Read [docs/context.md](./docs/context.md), [docs/specs.md](./docs/specs.md), and [docs/task_on_hand.md](./docs/task_on_hand.md). Clarify unanswered scope, threat-model, and acceptance criteria in one bundled question set (`.agents/skills/discover-and-spec/SKILL.md`).
2. **Spec / ADR:** Update [docs/specs.md](./docs/specs.md) with `FR-*`/`NFR-*`/`SEC-*` IDs, instantiate [docs/prp/0000-template.md](./docs/prp/0000-template.md) for medium/large tasks, and log lasting architectural choices in [docs/adr/](./docs/adr/) (`.agents/skills/write-adr/SKILL.md`).
3. **Isolate:** Never develop Tier 1/2 changes on `main`. Create an isolated worktree under `.worktrees/<task>`:
   - **PowerShell 7+:** `pwsh -NoProfile -File ./scripts/worktree.ps1 create <task> <type>/<task> main`
   - **Linux / WSL2:** `./scripts/worktree.sh create <task> <type>/<task> main`
4. **Implement:** Present a concrete step-by-step plan (files + verification criteria) and wait for explicit approval before editing code. Keep structural refactors, tests, and behavioral edits in separate atomic Conventional Commits (`.gitmessage`), updating checkboxes in [docs/task_on_hand.md](./docs/task_on_hand.md) only after verification.
5. **Verify (3-Layer Gate):**
   - **Layer 1:** Run `./scripts/verify.sh` or `pwsh -NoProfile -File ./scripts/verify.ps1` plus project tests (and `./tests/test_scripts.*` if scripts/hooks changed). Non-zero exit = **Blocker**.
   - **Layer 2:** Invoke the fresh-context read-only subagent [.agents/agents/auditor/agent.md](./.agents/agents/auditor/agent.md) against `docs/specs.md`, `docs/adr/`, security rules, and `GPL-3.0-or-later` compatibility. Resolve all **Blockers** and re-run L1 + L2.
   - **Layer 3:** Review the evidence summary and explicitly approve merging to `main` (then remove the worktree via `worktree.ps1 remove <task>` or `worktree.sh remove <task>`).
6. **Log / Handoff:** Run `.agents/skills/session-handoff/SKILL.md` before ending a session, switching tasks, or invoking `/compact`. It prunes [docs/task_on_hand.md](./docs/task_on_hand.md) and appends `<= 3` lines to [docs/development_log.md](./docs/development_log.md).

### 3.3 Practical Worktree Tips

- Gitignored files such as local `.env` or `node_modules/` are not copied automatically into `.worktrees/<task>`. Keep `.env` outside agent reach and share language caches or reinstall dependencies cleanly inside the worktree when needed.
- [.vscode/settings.json](./.vscode/settings.json) keeps `.worktrees/` **visible** in the VS Code/Antigravity Explorer while excluding it from global search noise (`search.exclude`) and file watchers (`files.watcherExclude`).

---

## 4. Antigravity Model Selection & Multi-Agent Orchestration

### 4.1 Choosing Between Orchestrator and Standalone Models

| Task Type | Recommended Setting | Reason |
| :--- | :--- | :--- |
| Standard features, multi-file refactors, routine bugfixes (**~70–80 % of daily work**) | **Orchestrator (Gemini 4 Neon)** | **Gemini 4 Neon** plans and verifies edge cases; **Gemini 4 Hydrogen** executes file edits, worktrees, and doc updates quickly while conserving Neon quota. |
| Security-critical code (auth, parsers, permissions, CI, hooks, scripts) | **Standalone Gemini 4 Neon** (`High` / `Extra`) | Enforces `Security > Performance > Usability` during every edit without delegating code generation to a lighter executor. |
| Discovery, specs (`discover-and-spec`), ADRs (`write-adr`), hard debugging | **Standalone Gemini 4 Neon** (`High` / `Extra`) | Pure reasoning work with minimal mechanical edits. |
| Critical Layer-2 security/logic audits | **Standalone Gemini 4 Neon** (or **Claude in `/swarm`**) | Deep reasoning or cross-model diversity catches subtle injection and boundary bugs reliably. |
| Trivial Tier-0 edits (typos, comments, formatting) | **Gemini 4 Hydrogen** | Zero planning overhead. |

### 4.2 Scaling Large Projects with Antigravity Machinery (Tier 2)

For complex or multi-module Tier-2 tasks, [.agents/skills/antigravity-orchestration/SKILL.md](./.agents/skills/antigravity-orchestration/SKILL.md) maps tasks to Antigravity's native modes:

| Situation | Recommended Mode / Tool |
| :--- | :--- |
| Broad, cleanly divisible multi-module build or independent cross-model audit | **`/swarm`** (+ Claude protocol) |
| Single acute, hard problem (race conditions, cryptography, deep performance bug) | **`/boost`** |
| Long-horizon autonomous multi-phase delivery or overnight work | **`/teamwork`** or **`/goal`** |
| Ambiguous, high-stakes architecture or security requirements | **`/grill-me`** + `discover-and-spec` |
| Deterministic programmatic fan-out over N files or review angles | **`run_workflow`** (`parallel` / `pipeline`) |

### 4.3 Using Limited Claude Models Effectively Inside `/swarm`

Standard **Orchestrator (Gemini 4 Neon)**, `invoke_subagent`, and `run_workflow` run on Gemini tiers only. **Explicit Claude model pinning is available inside `/swarm`.**

To get maximum value from limited Claude quota (following [claude-swarm-protocol.md](./.agents/skills/antigravity-orchestration/references/claude-swarm-protocol.md)):

1. Start your session with `/swarm` when tackling a large Tier-2 feature or security-sensitive milestone.
2. The coordinator inspects live account models first via `swarm(action="models", all=true)` instead of hardcoding model IDs.
3. **Claude is pinned strictly to high-leverage roles:**
   - **Cross-Model Layer-2 Security & Logic Auditor** (`workspace: "inherit"`): an independent Claude model audits Gemini-authored code against `docs/specs.md`, `docs/adr/`, and `GPL-3.0-or-later`.
   - **Architecture / ADR Challenger** (`workspace: "inherit"`): stress-tests threat boundaries and design trade-offs before implementation.
   - **At most one Critical Core Author** (`workspace: "share"`): only for a single security-critical or algorithmically complex module.
4. Routine parallel feature slices, tests, and documentation stay on Gemini (`workspace: "share"` for authors, `"inherit"` for L1 verifiers).
5. If a Claude worker hits quota or capacity limits, the coordinator switches it **in-place** with `swarm(action="model", ...)` to Gemini so zero conversation context is lost.

**Example `/swarm` Starter Prompt:**

```text
/swarm Implement <Tier-2 feature> per docs/specs.md (#FR-NNN, #SEC-NNN).
Follow .agents/skills/antigravity-orchestration/SKILL.md and references/claude-swarm-protocol.md:
- Check available models first via swarm(action="models", all=true).
- Use Gemini workers (workspace: "share") for parallel implementation slices and tests.
- Pin a Claude worker (workspace: "inherit") strictly as our Cross-Model Layer-2 Security & Logic Auditor.
- Land changes only after L1 verify.* and L2 (0 Blockers) pass.
```

---

## 5. Skills, Playbooks & Deterministic Security Guardrails

### 5.1 Deterministic `PreToolUse` Hooks (`.agents/hooks.json`)

Prompt rules alone can fail under context pressure or prompt injection. [.agents/hooks.json](./.agents/hooks.json) invokes [scripts/agent-guard.py](./scripts/agent-guard.py) (pure Python 3 stdlib, zero external dependencies) **before** tool execution:

- **Hard `deny` on destructive or mutating commands:** `rm -rf` / `rm -Rf` / `rm -r -f`, PowerShell `Remove-Item -Recurse -Force`, `git reset --hard`, `git clean -f`, `git push -f`/`--force`/`--force-with-lease`, `git checkout -f`/`--`, `git restore`, `gh auth token`, and mutating `gh` commands (`repo`, `pr`, `issue`, `release`, `secret`, `variable`, non-`GET` `gh api`).
- **Hard `deny` on secret file access:** blocks `read_file`, `view_file`, `write_file`, `edit_file` (and Antigravity aliases `write_to_file`, `replace_file_content`, `multi_replace_file_content`) plus direct shell reads (`cat`, `Get-Content`, etc.) on `.env`, `.env.*` (except `.env.example`), `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*.jks`, `*.keystore`, `id_rsa`, and `id_ed25519` (case-insensitive for Windows NTFS safety).
- **Mandatory `force_ask` on protected branches:** direct `git commit` while `HEAD` is on `main` or `master` (or if the target repo cannot be verified) triggers explicit confirmation.
- **Fail-closed:** malformed hook payloads default to `force_ask`.

### 5.2 Skills & Playbooks Quick Reference

| Skill / Playbook | When to Use | Example Prompt |
| :--- | :--- | :--- |
| `bootstrap-project` | Once right after forking/cloning | `Run bootstrap-project to set up this repo for a Python CLI.` |
| `discover-and-spec` | New features or unclear requirements | `Run discover-and-spec for user authentication.` |
| `write-adr` | Stack, architecture, security, or license decisions | `Write an ADR comparing SQLite vs. Postgres for local state.` |
| `worktree-task` | Isolating any Tier 1/2 change | `Create a worktree for feat/rate-limiter and track it in task_on_hand.md.` |
| `engineering-playbooks` (`debugging`) | Reproducible bugs | `Use the debugging playbook to investigate the parser crash on empty input.` |
| `engineering-playbooks` (`refactoring`) | Structural cleanup without behavior change | `Use the refactoring playbook to split config loading from validation.` |
| `engineering-playbooks` (`performance-investigation`) | Latency, memory, or CPU bottlenecks | `Use the performance-investigation playbook to profile startup latency.` |
| `engineering-playbooks` (`legacy-modernization`) | Dependency/runtime upgrades or strangler migrations | `Use the legacy-modernization playbook to migrate from v1 to v2 API.` |
| `audit-and-verify` | Before commit, merge, or handoff | `Run the 3-layer audit-and-verify gate on this branch.` |
| `session-handoff` | End of session, task switch, or before `/compact` | `Run session-handoff so we can safely /compact and resume later.` |
| `antigravity-orchestration` | Tier-2 multi-module or security-critical projects | `Plan this Tier-2 epic using antigravity-orchestration.` |

### 5.3 Verification & Self-Test Commands (Dual-OS)

```powershell
# Windows PowerShell 7+
pwsh -NoProfile -File ./scripts/verify.ps1
pwsh -NoProfile -File ./scripts/verify.ps1 -Strict -GitleaksExternal
pwsh -NoProfile -File ./tests/test_scripts.ps1
```

```sh
# Linux / WSL2 bash
./scripts/verify.sh
./scripts/verify.sh --strict --gitleaks-external
./tests/test_scripts.sh
```

`scripts/verify.*` also enforce `NFR-001` token budgets automatically (`AGENTS.md <= 70` lines without frontmatter, `always_on <= 6,000` bytes, frontmatter metadata `<= 4,500` bytes, each `SKILL.md <= 100` lines) as well as strict SHA-256 and structural parity between `USAGE.md` and `ANLEITUNG.md`. Use `/learn` to persist recurring project lessons into `.agents/rules/` or `.agents/skills/` rather than bloating `AGENTS.md`.

### 5.4 Read-Only GitHub Actions Inspector (`scripts/check-ci.py`)

To inspect GitHub Actions runs, job steps, and failure logs without exposing a PAT to the agent context, use [scripts/check-ci.py](./scripts/check-ci.py) (pure Python 3 stdlib, strictly HTTPS `GET` requests, automatic token redaction):

```sh
python ./scripts/check-ci.py --limit 3 --logs
python ./scripts/check-ci.py --branch main --wait --logs
```

Authentication priority (never printed to stdout/stderr):

1. **`gh` CLI keyring (recommended):** `gh auth login` with a fine-grained read-only PAT (`Actions: Read-only`, `Metadata: Read-only`) stored in the OS credential manager.
2. **Environment / local `.env` fallback:** `GITHUB_CI_READ_TOKEN` in process env or gitignored `.env`.
3. **Unauthenticated fallback:** reads public workflow/job status when no token is configured.

---

## 6. Troubleshooting & Common Pitfalls

- **WSL2 `git` warns `Git unavailable` inside a Windows-created `.worktrees/<task>`:** Git for Windows writes a `C:/...` path inside `.git` worktree pointer files, which Linux `/usr/bin/git` inside WSL2 cannot dereference. `scripts/verify.sh` falls back cleanly to `find` (ignoring `node_modules/`, `.venv/`, `target/`, etc.), while `./tests/test_scripts.sh` validates full Git + `worktree.sh` behavior inside `/tmp`. In CI or native WSL2 clones, `git` works directly.
- **`[WARN] gitleaks / shellcheck / PyYAML not installed` locally vs. `--strict` failure:** Default local runs warn when optional tools are absent; passing `--strict` / `-Strict` enforces fail-closed behavior (used in `.github/workflows/ci.yaml`). Install `gitleaks`, `shellcheck`, and `PyYAML` if you want `--strict` locally, or pass `--gitleaks-external` / `-GitleaksExternal` when Gitleaks runs as an external CI job.
- **Agent reports tool blocked when reading `.env`:** This is intentional ([scripts/agent-guard.py](./scripts/agent-guard.py)). Edit `.env` yourself, and keep only variable names and `CHANGE_ME_*` placeholders in `.env.example`.
- **Prompted on `git commit` (`force_ask`):** You are committing directly on `main` or `master`. Create an isolated worktree via `scripts/worktree.*` unless you intentionally want a Tier-0 exception.
