---
trigger: always_on
description: Enforces priority hierarchy, discovery-first planning, approval before coding, checkbox tracking, and minimal scope. Do not bypass for rapid prototyping.
---

# Core Workflow

1. **Trade-Offs:** Strictly enforce `Security > Performance > Usability`.
2. **Discovery-First:** Read `docs/context.md`, `docs/specs.md`, and `docs/task_on_hand.md` before proposing work. Surface ambiguities (scope, interfaces, threat bounds, acceptance criteria) in one bundled question set—never encode silent assumptions.
3. **Approval Gate:** Present a concrete step-by-step plan (files + verification criteria) and wait for explicit user approval before editing code on non-trivial tasks.
4. **Checkbox Discipline:** Maintain active steps in `docs/task_on_hand.md` (`- [ ]` / `- [x]`). Check off items only after verifying concrete output. Log blockers immediately.
5. **Minimal Scope:** Edit only approved in-scope files. Record unrelated debt as follow-up items in `docs/task_on_hand.md` instead of unsolicited refactoring.
6. **Persist Lessons:** Save recurring corrections via `/learn` to `.agents/rules/` or `.agents/skills/`.
