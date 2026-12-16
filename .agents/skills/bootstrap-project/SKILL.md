---
name: bootstrap-project
description: >-
  Initializes a freshly forked template repository: clarifies stack/license/forge,
  resets template state, configures dotfiles, and wires project verify hooks.
---

# Bootstrap Project (Post-Fork Setup)

Run once after forking this template to adapt it cleanly to a concrete project.

## Steps

1. **Clarify Project Parameters (One Bundled Set):**
   - Mission, target users, non-goals, and primary language/framework stack.
   - License confirmation (`GPL-3.0-or-later` default; if changed, record ADR + replace `LICENSE` + update `LICENSE` SHA-256 in `scripts/verify.*` and `SEC-003`).
   - Target forges (GitHub + Codeberg, or single forge) and target OSes (WSL2 + PowerShell 7+, or single OS).
2. **Initialize Living Docs:**
   - Populate `docs/context.md` and `docs/specs.md` (`FR-*`, `NFR-*`, `SEC-*`) via `.agents/skills/discover-and-spec/SKILL.md`.
   - Record stack ADR via `.agents/skills/write-adr/SKILL.md`.
   - Reset `docs/task_on_hand.md` for the first project feature; add a clean `## Project Initialization` separator at EOF of `docs/development_log.md` without editing template history.
3. **Configure Hygiene & Security:**
   - Replace placeholder contact in `SECURITY.md`.
   - Uncomment stack blocks in `.gitignore`, `.editorconfig`, and `.env.example` (never commit real `.env`).
   - Configure local commit template: `git config commit.template .gitmessage` (and optional `pre-commit install`).
4. **Wire Layer-1 Verification Hooks:**
   - Update `run_project_linters`, `run_project_tests`, and `run_project_security_checks` in `scripts/verify.sh` and `scripts/verify.ps1` (e.g., `reuse lint`, `osv-scanner`, `trivy fs .`, `cargo deny check licenses`, project test suite).
   - Mirror runtime setup in `.github/workflows/ci.yaml` and `.forgejo/workflows/ci.yaml` using SHA/digest pins only.
5. **Verify Baseline:**
   - Run `scripts/verify.*` and `tests/test_scripts.*` and confirm exit `0`.

## Exit Criteria

- [ ] `docs/context.md`, `docs/specs.md`, and stack ADR populated with zero template placeholders.
- [ ] `SECURITY.md` contact updated and project hooks wired in `scripts/verify.*`.
- [ ] L1 verification and self-tests exit `0`.
