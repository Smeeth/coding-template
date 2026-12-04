# Specifications (`docs/specs.md`)

> Single Source of Truth for `SEC-*`, `FR-*`, and `NFR-*` requirements. Layer-2 audits verify all diffs against this file.
> Status values: `Draft` | `Accepted` | `Implemented` | `Deprecated`.

## 1. Security & Licensing (`SEC`) — Priority 1

### SEC-001: Zero-Secret Repository Hygiene

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `.gitignore` blocks `.env`, `.env.*` (except `.env.example`), and key/cert files.
  - `.gitleaks.toml`, `.github/workflows/ci.yaml`, `.forgejo/workflows/ci.yaml`, and `scripts/verify.*` block tracked secret files and scan for leaks.
  - `.env.example` contains only `CHANGE_ME_*` placeholders.

### SEC-002: Least-Privilege, Input Validation & Deterministic Pinning

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Both CI workflows set `permissions: contents: read`, pin runners explicitly, pin actions by immutable commit SHA and container images by version + `@sha256` digest (zero `:latest` / `-latest` / floating `@main`), and include `renovate.json` for automated dual-forge pin updates.
  - `scripts/worktree.sh` and `scripts/worktree.ps1` reject path traversal (`..`, `/`, `\`) and invalid task names.

### SEC-003: Mandatory `GPL-3.0-or-later` License & Compatibility Gate

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Root `LICENSE` contains the verbatim canonical GNU GPLv3 text (`674` lines, `35,149` bytes LF, zero truncation).
  - Source/script files start with the 3-line header (relative path, purpose, `SPDX-License-Identifier: GPL-3.0-or-later`).
  - `.agents/rules/security-and-secrets.md`, `audit-and-verify`, and `auditor` flag proprietary, SSPL, and `GPL-2.0-only` conflicts as **Blockers**.

## 2. Functional Requirements (`FR`)

### FR-001: Dual-OS Scripts & Dual-Forge DRY CI

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - Feature parity across WSL2 Ubuntu (`scripts/verify.sh`, `scripts/worktree.sh` with `bash` + `set -euo pipefail`) and Windows PowerShell 7+ (`scripts/verify.ps1`, `scripts/worktree.ps1` with `#Requires -Version 7.0`, `Set-StrictMode -Version Latest`, `[CmdletBinding()]`).
  - `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` delegate verification to `./scripts/verify.sh` with zero GitHub-only actions on Forgejo.

### FR-002: `<First Project Feature — Populate After Fork via discover-and-spec>`

- **Status:** `Draft`
- **Acceptance Criteria:** `<Testable pass/fail criteria + PRP/ADR links>`

## 3. Non-Functional Requirements (`NFR`)

### NFR-001: Hard-Enforced Agent Token Efficiency

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `AGENTS.md`: no YAML frontmatter, `<= 70` lines, `@path` pointers only.
  - Combined `AGENTS.md` + all `always_on` rules `<= 6,000` bytes (`<= 1,500` est. tokens via `ceil(bytes / 4)`).
  - Every `.agents/skills/*/SKILL.md` `<= 100` lines; verbose references live in `references/`.
  - `docs/task_on_hand.md` stays pruned; `docs/development_log.md` stays append-only with `<= 3` lines per entry.

### NFR-002: Cross-OS Git Hygiene

- **Status:** `Accepted`
- **Acceptance Criteria:**
  - `.gitattributes` and `.editorconfig` enforce UTF-8, LF default, LF for `*.sh`, CRLF for `*.ps1`, and binary markers.
