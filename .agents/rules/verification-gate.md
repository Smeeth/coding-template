---
trigger: model_decision
description: Activate before commits, merges, releases, or task completion to run the 3-layer verification gate. Do not use during early brainstorming prior to implementation.
---

# 3-Layer Verification Gate

No implementation task is complete until all three layers pass with real evidence.

1. **Layer 1 — Deterministic Checks:** Run `./scripts/verify.sh` (Linux/WSL2) or `pwsh -File ./scripts/verify.ps1` (PowerShell 7+) plus project tests. Report exact commands and exit codes; never fabricate passes. Non-zero exit = immediate **Blocker**.
2. **Layer 2 — Independent Audit:** Invoke `.agents/agents/auditor/agent.md` with fresh context on the diff against `docs/specs.md`, `docs/adr/`, `.agents/rules/security-and-secrets.md`, and `GPL-3.0-or-later` license compatibility. Resolve all **Blockers** and re-run L1+L2; resolve or document **Warnings**.
3. **Layer 3 — Human Approval:** Present changed files, L1 evidence, L2 findings, and rollback/risk notes. Merge to `main` only after explicit human sign-off.
