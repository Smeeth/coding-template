# ADR-0004: Deterministic Hooks, Fail-Closed Verification, Risk Triage & Antigravity Orchestration

- **Status:** `Accepted`
- **Date:** `2026-12-16`
- **Owners:** Template Architecture
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `SEC-003`, `FR-001`, `NFR-001`, `NFR-003`), `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md`, `docs/adr/0003-ci-immutable-pinning-mit-gitleaks-and-playbooks.md`

## 1. Context

Template v1 enforced safety and token hygiene primarily through prompt prose, lacked automated script self-tests, contained injection/fail-open gaps in `scripts/verify.*` and `scripts/worktree.*`, scanned untracked dependency directories, and applied identical process ceremony to trivial typos and multi-module features without guiding Antigravity `/swarm` + Claude cross-model orchestration.

## 2. Decision

1. **Deterministic PreToolUse Guard (`.agents/hooks.json` + `scripts/agent-guard.py`):** Block destructive shell deletes/resets/force-pushes and direct agent access to real `.env` / private-key files via `"decision": "deny"`, require `"force_ask"` for direct `git commit` on `main`/`master`, and fail closed (`force_ask`) on payload parse errors using pure Python 3 stdlib (exiting `0` on all valid JSON responses so Windows/Linux fallback chaining works cleanly).
2. **Hardened, `.gitignore`-Aware `verify.*` / `worktree.*` + Dual-OS Self-Tests (`tests/`):** Fix path-string code injection, validate `branch_name`/`base_ref` against leading `-`, catch subdirectory `.env` files, remove `^docs/adr/` from `.gitleaks.toml` allowlist, pin `.pre-commit-config.yaml` by commit SHA, verify `LICENSE` via exact SHA-256, enumerate files via `git ls-files -co --exclude-standard`, enforce 3-line SPDX headers + `NFR-001` byte ceilings in `verify.*`, add `--strict`/`--gitleaks-external`, and ship `tests/test_scripts.sh` + `tests/test_scripts.ps1`.
3. **3-Tier Risk Triage & Rule Deduplication:** Classify tasks into `Tier 0` (L1 only), `Tier 1` (worktree + L1 + focused L2), and `Tier 2` (full loop + orchestration), while deduplicating `AGENTS.md` and `.agents/rules/` (`always_on <= 4,500` B target, metadata `<= 4,500` B).
4. **On-Demand Antigravity Orchestration & Everyday Skills:** Add `.agents/skills/antigravity-orchestration/` (including quota-aware `/swarm` Claude pinning for Cross-Model L2 Audits and Architecture Challengers with lossless `swarm(action="model")` fallback), `engineering-playbooks/references/debugging.md`, and `bootstrap-project/SKILL.md`, plus read-only discovery tools (`grep_search`, `find_by_name`) for `.agents/agents/auditor/agent.md`.

## 3. Rejected Alternatives

- **Prompt-only prohibitions without `.agents/hooks.json`:** Leaves destructive commands and `.env` reads vulnerable to model mistakes or prompt injection.
- **Hardcoding Claude model names inside `invoke_subagent` or `run_workflow`:** Unsupported by those primitives (which only accept Gemini tiers); `/swarm` is the native mechanism supporting explicit model pinning via live `swarm(action="models")` lookup.
- **Unconditional full ceremony for trivial edits:** Causes rule fatigue and tempts contributors to bypass verification on high-risk Tier-2 work.

## 4. Consequences

- **Security:** Closes script injection, branch-flag injection, subdir `.env` blind spots, mutable pre-commit tags, and prompt-only safety enforcement; enables Cross-Model Claude L2 audits inside `/swarm`.
- **Performance:** `.gitignore`-aware file enumeration and single-batch Python config/SPDX/budget checks cut verification latency; `always_on` footprint drops below `4,000` bytes.
- **Usability:** Tier-0 fast path avoids unnecessary ceremony, `.worktrees` stays visible in Explorer, and `debugging` + `bootstrap-project` streamline day-to-day adoption.
- **Trade-Offs:** Strict CI checks (`--strict`) require `shellcheck` and `PyYAML` on runners (default Forgejo CI runs `--gitleaks-external` without `--strict` unless those tools are present).
