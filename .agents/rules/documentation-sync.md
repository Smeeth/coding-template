---
trigger: model_decision
description: Activate on requirement, architecture, scope, task-state, or handoff changes to keep docs/ synced.
---

# Documentation Sync Invariants

- `docs/context.md`: update only on mission, scope, stack, or threat-model shifts.
- `docs/specs.md`: update whenever `FR-*`, `NFR-*`, or `SEC-*` criteria change.
- `docs/adr/NNNN-*.md`: immutable architectural decisions; supersede via `Superseded by ADR-NNNN` (skill: `.agents/skills/write-adr/SKILL.md`).
- `docs/task_on_hand.md`: prune completed noise; keep active task, branch, blockers, open checkboxes, and next step.
- `docs/development_log.md`: strictly append-only; `<= 3` lines per entry (skill: `.agents/skills/session-handoff/SKILL.md`).
- `USAGE.md` <-> `ANLEITUNG.md`: `USAGE.md` is SoT; keep `ANLEITUNG.md` a faithful German translation with synced `[//]: # (usage-sha256: ...)` marker (`scripts/verify.*`).
