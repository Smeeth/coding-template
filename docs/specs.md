# Specifications (`docs/specs.md`)

> Single Source of Truth for `SEC-*`, `FR-*`, and `NFR-*` requirements. Layer-2 audits verify all diffs against this file.
> Status values: `Draft` | `Accepted` | `Implemented` | `Deprecated`.

## 1. Security & Licensing (`SEC`) — Priority 1

### SEC-001: Zero-Secret Repository Hygiene

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `.gitignore` blocks `.env`, `.env.*` (except `.env.example`), and key/cert files across root and subdirectories.
  - `.gitleaks.toml` allowlists only `.env.example`, `.gitleaks.toml`, documented placeholder regexes, and the public `GPL-3.0-or-later` SPDX identifier (no broad `docs/adr/` path exemption).
  - `.github/workflows/ci.yaml`, `.forgejo/workflows/ci.yaml`, and `scripts/verify.*` block tracked root/subdirectory secret files and scan for leaks; `.env.example` contains only `CHANGE_ME_*` placeholders.

### SEC-002: Least-Privilege, Input Validation, Hooks & Deterministic Pinning

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Both CI workflows set `permissions: contents: read`, pin runners explicitly, pin actions and `.pre-commit-config.yaml` hooks by immutable 40-char commit SHA and OCI images by version + `@sha256` digest, and include `renovate.json`.
  - `scripts/worktree.sh` and `scripts/worktree.ps1` reject path traversal (`..`, `/`, `\`), invalid task names, leading `-` in `branch_name`/`base_ref`, and invalid `git check-ref-format --branch` names.
  - `scripts/verify.sh` and `scripts/verify.ps1` pass file paths safely without script-string interpolation and enforce workflow `permissions` + SHA/digest pins.
  - `.agents/hooks.json` + `scripts/agent-guard.py` deterministically deny destructive commands, `gh auth token` / mutating `gh` operations, and direct file/shell `.env`/private-key access, prompt (`force_ask`) on direct commits to `main`/`master`, and fail closed on invalid payloads.
  - `scripts/check-ci.py` performs strictly read-only HTTPS `GET` inspection of GitHub Actions runs/logs via `gh` keyring, env/dotenv fallback, or unauthenticated public API with automatic token redaction.

### SEC-003: Mandatory `GPL-3.0-or-later` License & Compatibility Gate

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Root `LICENSE` matches the canonical GNU GPLv3 SHA-256 (`3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`), verified by `scripts/verify.*`.
  - Source/script files under `scripts/` and `tests/` start with the 3-line header (relative path, purpose, `SPDX-License-Identifier: GPL-3.0-or-later`), verified automatically by `scripts/verify.*`.
  - `.agents/rules/security-and-secrets.md`, `audit-and-verify`, and `auditor` flag proprietary, SSPL, and `GPL-2.0-only` conflicts as **Blockers**.

## 2. Functional Requirements (`FR`)

### FR-001: Dual-OS Scripts, Self-Tests & Dual-Forge DRY CI

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Feature parity across WSL2 Ubuntu (`scripts/verify.sh`, `scripts/worktree.sh`) and Windows PowerShell 7+ (`scripts/verify.ps1`, `scripts/worktree.ps1`), including `.gitignore`-aware file discovery, `--strict`/`-Strict`, `--gitleaks-external`/`-GitleaksExternal`, and deterministic `USAGE.md` <-> `ANLEITUNG.md` SHA-256 + structural parity verification.
  - Automated dual-OS self-tests (`tests/test_scripts.sh`, `tests/test_scripts.ps1`) cover worktree validation, verify failure/injection/gitignore/guide-parity cases, `check-ci.py`, and `agent-guard.py` hook decisions.
  - `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` delegate verification to `./scripts/verify.sh` and `./tests/test_scripts.sh` with zero GitHub-only actions on Forgejo.

### FR-002: `<First Project Feature — Populate After Fork via discover-and-spec>`

- **Status:** `Draft`
- **Acceptance Criteria:** `<Testable pass/fail criteria + PRP/ADR links>`

## 3. Non-Functional Requirements (`NFR`)

### NFR-001: Hard-Enforced Agent Token Efficiency

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `AGENTS.md`: no YAML frontmatter, `<= 70` lines, `@path` pointers only.
  - Combined `AGENTS.md` + all `always_on` rules `<= 6,000` bytes (target `<= 4,500` bytes).
  - Combined YAML frontmatter metadata across conditional rules, skills, and agents `<= 4,500` bytes.
  - Every `.agents/skills/*/SKILL.md` `<= 100` lines; `docs/task_on_hand.md` stays pruned; `docs/development_log.md` stays append-only with `<= 3` lines per entry.
  - `scripts/verify.*` enforces `AGENTS.md`, `always_on`, frontmatter metadata, and `SKILL.md` limits automatically.

### NFR-002: Cross-OS Git Hygiene

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `.gitattributes` and `.editorconfig` enforce UTF-8, LF default, LF for `*.sh`/`*.py`, CRLF for `*.ps1`, and binary markers.

### NFR-003: Risk-Tiered Workflow & Antigravity Multi-Agent Orchestration

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `AGENTS.md`, `.agents/rules/`, and `audit-and-verify` classify changes into `Tier 0` (L1 only), `Tier 1` (worktree + L1 + L2), and `Tier 2` (full loop + orchestration).
  - `.agents/skills/antigravity-orchestration/` guides mode selection (`/swarm`, `/boost`, `/teamwork`, `/grill-me`, `/goal`, `run_workflow`) and quota-aware `/swarm` Claude pinning (Cross-Model L2 Auditor, Architecture Challenger) with lossless `swarm(action="model")` fallback.
