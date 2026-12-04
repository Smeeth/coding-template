# ADR-0002: Dual-Forge CI, Dual-OS Scripts, GPL-3.0-or-Later Gate & Hard Token Ceilings

- **Status:** `Accepted` *(CI pinning and Gitleaks image refined by ADR-0003)*
- **Date:** `2026-12-04`
- **Owners:** Template Architecture
- **Refs:** `docs/specs.md` (`SEC-002`, `SEC-003`, `FR-001`, `NFR-001`, `NFR-002`), `docs/adr/0001-vibe-coding-conventions.md`

## 1. Context

Initial template prose in German pushed the combined `always_on` footprint to `7,747` bytes (`1,937` est. tokens), GitHub Actions alone locked out Codeberg/Forgejo hosting, POSIX `sh`-only scripts lacked native Windows PowerShell 7+ parity, and a placeholder `LICENSE` omitted enforceable `GPL-3.0-or-later` compliance.

## 2. Decision

1. **Hard Token Ceilings & Terse English:** Standardize all repo docs/rules/skills in dense imperative technical English with hard ceilings: `AGENTS.md <= 70` lines, combined `always_on <= 6,000` bytes (`<= 1,500` est. tokens), `SKILL.md <= 100` lines, pruned `docs/task_on_hand.md`, and `<= 3` lines per `docs/development_log.md` entry.
2. **Dual-Forge DRY CI:** Maintain `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` (strictly `.yaml`), both delegating checks to `./scripts/verify.sh`. Forgejo uses `https://code.forgejo.org/actions/checkout@v4.2` and `docker://zricethezav/gitleaks:v8.24.2` with zero GitHub-proprietary actions and zero `:latest` tags.
3. **Dual-OS Script Parity:** Ship `scripts/verify.sh` + `scripts/worktree.sh` (`bash`, `set -euo pipefail`, LF) alongside `scripts/verify.ps1` + `scripts/worktree.ps1` (`#Requires -Version 7.0`, `Set-StrictMode -Version Latest`, `[CmdletBinding()]`, CRLF) with OS routing in `AGENTS.md` and skills.
4. **Canonical `GPL-3.0-or-later` Compliance:** Ship verbatim canonical `LICENSE` (`674` lines, `35,149` bytes LF), mandate 3-line SPDX headers on source/script files, and enforce a Layer-2 license Blocker gate against proprietary, SSPL, and `GPL-2.0-only` conflicts.

## 3. Rejected Alternatives

- **GitHub-only CI with mirrored YAML logic:** Locks out Codeberg/Forgejo and causes drift between duplicated YAML checks.
- **WSL-only scripts (no PowerShell 7+):** Forces native Windows contributors into WSL2 even for basic worktree and verification tasks.
- **Unenforced license placeholder:** Leaves downstream forks vulnerable to accidental GPL-incompatible dependency ingestion.
- **Soft token guidelines without byte ceilings:** Allows gradual prompt bloat that degrades model focus and consumes project rule budget.

## 4. Consequences

- **Security:** Adds verifiable canonical license integrity, dependency license blocker audits, dual-forge pinned secret scanning, and strict input validation on both shells.
- **Performance:** Cuts `always_on` context footprint by >30% (to `<= 6,000` bytes / `<= 1,500` est. tokens), preserving >92% of the 20k rules budget for project rules.
- **Usability:** First-class parity on WSL2 Ubuntu, Windows PowerShell 7+, GitHub, and Codeberg.
- **Trade-Offs:** Dual-OS scripts require keeping `.sh` and `.ps1` checks aligned; enforced `verify.*` catches drift early.
