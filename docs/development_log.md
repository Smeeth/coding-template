# Entwicklungsprotokoll (`docs/development_log.md`)

> **STRIKTE APPEND-ONLY-REGEL:**
> Bestehende Einträge in dieser Datei werden **niemals** umgeschrieben, gekürzt, umsortiert oder gelöscht.
> Korrekturen oder Rücknahmen erfolgen ausschließlich über einen neuen datierten Eintrag am Ende dieser Datei.

## Eintragsformat

```markdown
## YYYY-MM-DD — <Kurztitel der Änderung>

- **Änderung:** Was konkret erstellt, geändert oder verifiziert wurde.
- **Ursache:** Auslösender Task, Spec-ID, Bug oder Architekturentscheidung.
- **Verifikation:** Ausgeführte Checks/Audits und deren reales Ergebnis.
- **Referenzen:** Relevante Pfade, ADRs, PRPs oder Commit-Hashes.
```

---

## 2026-12-04 — Initiales Universal Vibe-Coding Template erstellt

- **Änderung:** Sprach-, framework- und zweckunabhängiges Vorlagen-Repository aufgebaut: `AGENTS.md`, 6 flache Regeln unter `.agents/rules/`, 5 prozedurale Skills unter `.agents/skills/`, schreibgeschützter Subagent `.agents/agents/auditor/agent.md`, lebende Projektdokumentation unter `docs/` (inkl. `ADR-0001` und PRP-Vorlage), universelle Dotfiles, GitHub-Actions-CI-Skelett, POSIX-Skripte (`scripts/verify.sh`, `scripts/worktree.sh`) und Root-Standarddokumente.
- **Ursache:** Schaffung einer wiederverwendbaren Ausgangsbasis nach Google-Antigravity-IDE-Spezifikationen zur Vermeidung von Kontextverlust, Architektur-Erosion, ungetesteten Änderungen auf `main` und Secret-Leaks.
- **Verifikation:** Vollständiges Selbst-Audit (Frontmatter-Validierung, Regel-Flachheit, Skill-Limits, Pfad- und `@`-Referenzkonsistenz, Syntaxchecks für Configs und POSIX-Skripte, Token-Budget-Prüfung).
- **Referenzen:** `AGENTS.md`, `docs/adr/0001-vibe-coding-conventions.md`, `docs/specs.md`, `scripts/verify.sh`, `scripts/worktree.sh`

- **2026-12-04 — Dual-forge, dual-OS, GPL-3.0-or-later & token-efficiency refactor:** Rewrote docs/rules/skills in terse English (`always_on <= 6,000` B), added Codeberg `.forgejo/workflows/ci.yaml`, PowerShell 7+ script parity, canonical GPLv3 `LICENSE`, and SPDX/license gates.
  **Verify:** `verify.ps1` & WSL2 `verify.sh` exited `0`; `always_on` `5,091` B (`1,273` tok); `LICENSE` `674` L / `35,149` B. **Refs:** `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md`, `AGENTS.md`, `scripts/verify.ps1`, `.forgejo/workflows/ci.yaml`.

- **2026-12-04 — Fix `@problems` diagnostics (Markdownlint + PowerShell conventions):** Added `.markdownlint.yaml` (`MD013: false`), fixed 51 `MD022`/`MD031`/`MD032`/`MD033` issues across 11 `.md` files, and hardened `scripts/worktree.ps1` (`Stop-WithError`, `Test-TaskName`, `Get-RepoPath`, `\A...\z`).
  **Verify:** L1 `verify.ps1` & WSL2 `verify.sh` exited `0`, `0` markdownlint errors (`always_on` `5,093` B); L2 `auditor` `PASS` (`0` Blockers). **Refs:** `.markdownlint.yaml`, `scripts/worktree.ps1`, `docs/task_on_hand.md`.

- **2026-12-04 — Immutable CI pinning, MIT Gitleaks OCI scan, Renovate & engineering-playbooks:** Replaced proprietary `gitleaks-action` (root-commit bug + Node 20) with MIT `ghcr.io/gitleaks/gitleaks:v8.30.1@sha256` + `safe.directory`, SHA-pinned `actions/checkout@v7.0.1` on both forges, added `renovate.json` (incl. Forgejo URL manager), `ADR-0003`, and on-demand `engineering-playbooks` skill.
  **Verify:** L1 `verify.ps1` & WSL2 `verify.sh` exit `0` (`PyYAML`/JSON/regex OK, `always_on` `5,093` B); L2 `auditor` `PASS` (`0` Blockers, `[W-01]`–`[W-04]` resolved). **Refs:** `.github/workflows/ci.yaml`, `.forgejo/workflows/ci.yaml`, `renovate.json`, `.agents/skills/engineering-playbooks/`, `docs/adr/0003-ci-immutable-pinning-mit-gitleaks-and-playbooks.md`.

- **2026-12-16 — Template v2 hardening, token efficiency & Antigravity orchestration:** Closed script/worktree injection and subdir `.env` gaps, added `.agents/hooks.json` + `agent-guard.py`, `.gitignore`-aware `verify.*`, dual-OS `tests/`, 3-tier triage (`always_on` < 4 KB), `antigravity-orchestration` (Claude `/swarm`), `debugging` playbook, and `bootstrap-project`.
  **Verify:** L1 `verify.ps1`/`verify.sh` exit `0`, `test_scripts.ps1` `23/23`, `test_scripts.sh` `24/24` (`always_on=3,604 B`, `metadata=3,119 B`). **Refs:** `docs/adr/0004-security-hooks-triage-and-antigravity-orchestration.md`, `scripts/verify.*`, `scripts/agent-guard.py`, `tests/test_scripts.*`, `.agents/skills/antigravity-orchestration/`.

- **2026-12-16 — Project usage guides (`USAGE.md` & `ANLEITUNG.md`):** Added step-by-step English guide (`USAGE.md`) and German translation (`ANLEITUNG.md`) covering bootstrap, risk tiers, Orchestrator vs. Claude `/swarm`, hooks, dual-OS verification, and troubleshooting, linked from `README.md`.
  **Verify:** Pending L1 + L2 gate. **Refs:** `USAGE.md`, `ANLEITUNG.md`, `README.md`, `docs/task_on_hand.md`.

- **2026-12-16 — Gitleaks CI fix, guide parity gate & read-only `check-ci.py`:** Allowlisted `GPL-3.0-or-later` SPDX false positive in `.gitleaks.toml`, enforced `USAGE.md` <-> `ANLEITUNG.md` SHA-256/structural parity in `verify.*`, added read-only `scripts/check-ci.py`, and blocked `gh auth token`/mutating `gh`/shell `.env` reads in `agent-guard.py`.
  **Verify:** Pending L1/L2 & live CI run. **Refs:** `.gitleaks.toml`, `scripts/check-ci.py`, `scripts/verify.*`, `scripts/agent-guard.py`, `tests/test_scripts.*`.
