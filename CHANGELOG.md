# Changelog

Notable changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Read-only GitHub Actions CI inspector (`scripts/check-ci.py`) using `gh` keyring, env/dotenv fallback, or public HTTPS `GET` API with automatic token redaction.
- Deterministic `USAGE.md` <-> `ANLEITUNG.md` SHA-256 drift blocker and structural parity check in `scripts/verify.*`, backed by `documentation-sync.md`, `auditor`, and self-tests.
- Deterministic Antigravity `PreToolUse` lifecycle guard (`.agents/hooks.json` + `scripts/agent-guard.py`) blocking destructive shell operations and real `.env`/key file access, and prompting on direct `main`/`master` commits.
- Dual-OS automated self-tests (`tests/test_scripts.sh`, `tests/test_scripts.ps1`) covering `worktree.*`, `verify.*`, and `agent-guard.py`.
- On-demand skills & playbooks: `.agents/skills/antigravity-orchestration/` (incl. quota-aware `/swarm` Claude pinning protocol), `.agents/skills/bootstrap-project/`, and `.agents/skills/engineering-playbooks/` (refactoring, performance investigation, legacy modernization, and systematic debugging).
- Immutable CI pinning (`actions/checkout@v7.0.1` SHA, MIT `ghcr.io/gitleaks/gitleaks:v8.30.1@sha256` OCI scan), `renovate.json` (incl. Forgejo URL manager), `ADR-0003`, and `ADR-0004`.
- Dual-forge DRY CI via `.forgejo/workflows/ci.yaml` alongside `.github/workflows/ci.yaml`, native Windows PowerShell 7+ parity scripts (`scripts/verify.ps1`, `scripts/worktree.ps1`), and canonical GNU GPLv3 `LICENSE`.

### Changed

- Introduced 3-tier risk triage (`Tier 0` / `Tier 1` / `Tier 2`) and deduplicated `AGENTS.md` + `.agents/rules/` (`always_on` reduced below `4,000` bytes; frontmatter metadata below `3,500` bytes).
- Upgraded `scripts/verify.*` to `.gitignore`-aware `git ls-files` discovery, single-batch Python validation, `--strict` / `--gitleaks-external` flags, automated SPDX header checks, workflow `permissions`/pin checks, and automated `NFR-001` budget enforcement.
- Expanded `.agents/agents/auditor/agent.md` read-only tools (`read_file`, `grep_search`, `find_by_name`) and removed `**/.worktrees` from VS Code `files.exclude` so active worktrees stay visible in Explorer.

### Security

- Closed path-string script injection in `verify.ps1` and `verify.sh`, hardened `branch_name`/`base_ref` validation (`git check-ref-format --branch`, leading `-` block) in `worktree.*`, caught subdirectory `.env` files, removed `^docs/adr/` from `.gitleaks.toml` allowlist, pinned `.pre-commit-config.yaml` by commit SHA, and switched `LICENSE` verification to exact SHA-256.
