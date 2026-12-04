# Project Context (`docs/context.md`)

> Immutable project foundation. Populate after fork; edit only on fundamental scope or stack changes.

## 1. Mission

- **Project:** `<PROJECT_NAME>`
- **Problem:** `<Concise problem statement and target user>`
- **Success Metrics:** `<Objective pass/fail criteria>`

## 2. Priority Hierarchy

`Security > Performance > Usability` — higher tier wins every trade-off.

## 3. Scope & Non-Goals

- **In Scope:** `<Core deliverables>`
- **Non-Goals:** `<Explicit exclusions>`

## 4. Tech Stack & Runtime (Placeholders)

| Layer | Selection | ADR |
| :--- | :--- | :--- |
| Language(s) | `<e.g., Go / Python / TypeScript / Rust / Bash>` | `<ADR ref>` |
| Libraries / Frameworks | `<Minimal, GPL-3.0-or-later compatible>` | `<ADR ref>` |
| Storage / State | `<Files / SQLite / Postgres / None>` | `<ADR ref>` |
| Target Runtimes | `WSL2 Ubuntu (bash) + Windows PowerShell 7+ (pwsh)` | `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md` |
| Forges / CI | `GitHub (.github/workflows/ci.yaml) + Codeberg (.forgejo/workflows/ci.yaml)` | `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md` |

## 5. Threat Model & License Boundary

- **Trust Boundaries:** `<Untrusted inputs: CLI, files, env vars, network payloads>`
- **Secrets:** Never in Git. Local `.env` (gitignored) from `.env.example`; production via dedicated secret store.
- **Permissions:** Strict least-privilege (`permissions: contents: read`, non-root containers).
- **License:** `GPL-3.0-or-later` (`LICENSE`). Proprietary, SSPL, and `GPL-2.0-only` dependencies/assets are forbidden.

## 6. References

`AGENTS.md` | `docs/specs.md` | `docs/task_on_hand.md` | `docs/development_log.md` | `docs/adr/` | `docs/prp/`
