---
trigger: model_decision
description: Activate for Git branches, worktrees, commits, merges, or pull requests. Do not use for read-only git status or log inspection.
---

# Git Hygiene & Isolated Worktrees

1. **Protect `main`:** Never develop features, fixes, or experiments directly on `main`. Isolate work under `.worktrees/<task-name>` using `./scripts/worktree.sh` (Linux/WSL2) or `pwsh -File ./scripts/worktree.ps1` (PowerShell 7+).
2. **Branch Naming:** `<type>/<short-kebab-title>` (e.g., `feat/input-validator`, `fix/ci-scan`, `docs/adr-0002`).
3. **Atomic Conventional Commits:** One logical change per commit using `.gitmessage` types (`feat`, `fix`, `security`, `docs`, `refactor`, `test`, `chore`). Separate formatting/refactors from behavioral edits. Inspect `git status` and `git diff --staged` before committing.
4. **Cleanup & Safety:** Remove merged worktrees via `worktree.sh remove` / `worktree.ps1 remove`. Never force-push or rewrite shared history without explicit approval.
