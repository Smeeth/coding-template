# Changelog

Notable changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Dual-forge DRY CI via `.forgejo/workflows/ci.yaml` (Codeberg/Forgejo, pinned OCI Gitleaks + Forgejo checkout) alongside `.github/workflows/ci.yaml`, both delegating to `./scripts/verify.sh`.
- Native Windows PowerShell 7+ parity scripts (`scripts/verify.ps1`, `scripts/worktree.ps1`) matching WSL2 Ubuntu bash scripts (`scripts/verify.sh`, `scripts/worktree.sh`).
- Canonical verbatim GNU GPLv3 `LICENSE` (`GPL-3.0-or-later`), mandatory 3-line SPDX file header policy, and Layer-2 dependency license-compatibility Blocker gate.
- `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md` and dual-remote Git push snippet in `README.md`.

### Changed

- Refactored all rules, skills, auditor instructions, docs, and dotfiles into terse technical English, reducing combined `always_on` context footprint below `6,000` bytes (`<= 1,500` est. tokens) and `AGENTS.md` below `70` lines.
- Upgraded Linux/WSL2 scripts to `bash` with `set -euo pipefail` and added dual-OS shell routing in `AGENTS.md` and skills.
- Enforced ongoing token hygiene in `.agents/rules/documentation-sync.md` (pruned `docs/task_on_hand.md`, `<= 3`-line append-only `docs/development_log.md`).

### Security

- Added canonical `LICENSE` integrity verification, non-comment `:latest` detection, and working-tree secret/conflict checks to both `scripts/verify.sh` and `scripts/verify.ps1`.
- Enforced explicit Blocker rejection of proprietary, SSPL, and `GPL-2.0-only` conflicts across rules, skills, and the read-only auditor.
