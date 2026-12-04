# ADR-0001: Universal Vibe-Coding & Antigravity Repository Conventions

- **Status:** `Accepted` *(refined by ADR-0002)*
- **Date:** `2026-12-04`
- **Owners:** Template Architecture
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `FR-001`, `NFR-001`, `NFR-002`), `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md`

## 1. Context

Unstructured AI-assisted coding suffers from four recurring failure modes: cross-session context loss, architecture drift, untested commits on `main`, and secret leaks. Antigravity enforces a 20,000-token rules budget, flat `.agents/rules/` discovery, and progressive disclosure via `.agents/skills/*/SKILL.md`.

## 2. Decision

Establish a language-agnostic repository structure built on five pillars:

1. Frontmatter-free root `AGENTS.md` with `@path` pointers (never inline `@[...]`) and priority hierarchy `Security > Performance > Usability`.
2. Flat `.agents/rules/*.md` split across minimal `always_on`, on-demand `model_decision`, and file-scoped `glob` rules.
3. Progressive `.agents/skills/<name>/SKILL.md` workflows (never deprecated `.agents/workflows/`) plus read-only `.agents/agents/auditor/agent.md` for Layer-2 verification.
4. Living `docs/` (`context.md`, `specs.md`, `prp/`, `adr/`, `task_on_hand.md`, append-only `development_log.md`).
5. Language-agnostic dotfiles, Gitleaks config, CI gates, and isolated worktree/verify scripts.

## 3. Rejected Alternatives

- **Monolithic `AGENTS.md` with inline `@[...]`:** Exhausts the rules budget and dilutes critical safety invariants.
- **Legacy `.agents/workflows/`:** Deprecated format lacking Agent-Skills progressive disclosure (`SKILL.md` + `references/`).
- **Stack-specific starter template:** Introduces lock-in and noise for polyglot, infra, script, or docs repositories.

## 4. Consequences

- **Security:** Enforces zero-secret checks, worktree isolation, least-privilege CI, and independent Layer-2 audits.
- **Performance:** Minimizes persistent context footprint via progressive disclosure.
- **Usability:** Clear onboarding and reproducible handoffs across sessions and LLMs.
- **Trade-Offs:** Adds intentional process discipline (discovery, worktrees, 3-layer gate) on non-trivial changes.
