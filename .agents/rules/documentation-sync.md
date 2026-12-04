---
trigger: model_decision
description: Activate on requirement, architecture, scope, task-state, or handoff changes to sync docs/ and enforce token hygiene. Do not use for read-only lookups without state changes.
---

# Documentation Sync & Token Hygiene

Keep `docs/` synchronized with code and decisions. Stale docs are defects.

| File | Update Trigger & Rule |
| :--- | :--- |
| `docs/context.md` | Update only on mission, scope, stack, or threat-model changes. |
| `docs/specs.md` | Update whenever `FR-*`, `NFR-*`, or `SEC-*` requirements change. |
| `docs/adr/NNNN-*.md` | Add sequential ADR for lasting architectural, stack, or security decisions; supersede old ADRs via status `Superseded by NNNN` without rewriting history. |
| `docs/task_on_hand.md` | Update at task start, milestones, and handoff. **Prune completed noise**—keep only active task, branch/worktree, open blockers, remaining checkboxes, and next action. |
| `docs/development_log.md` | **Strictly append-only.** Never edit, reorder, or delete prior entries. Append **`<= 3` lines per entry** (date + title, change/cause/verification, refs). |
