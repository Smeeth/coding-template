---
name: engineering-playbooks
description: >-
  Runs structured, language-agnostic on-demand playbooks for safe refactoring,
  evidence-driven performance investigation, and incremental legacy
  modernization without inflating always_on context. Activate when planning or
  executing non-trivial refactors, bottleneck investigations, or legacy
  migrations. Do not use for routine small bugfixes, greenfield feature
  discovery (use discover-and-spec), or formatting-only edits.
---

# Engineering Playbooks (On-Demand)

Select **only** the matching playbook reference below so unrelated checklists stay out of context. Enforce `Security > Performance > Usability` throughout.

## Playbook Routing

| Scenario | Load Reference |
| :--- | :--- |
| Behavior-preserving structural cleanup or decomposition | [references/refactoring.md](./references/refactoring.md) |
| Latency, throughput, memory, or CPU bottleneck analysis | [references/performance-investigation.md](./references/performance-investigation.md) |
| Incremental upgrade, dependency replacement, or strangler migration | [references/legacy-modernization.md](./references/legacy-modernization.md) |

## Shared Execution Protocol

1. **Read Baseline & Scope:** Load `docs/context.md`, `docs/specs.md`, and `docs/task_on_hand.md` plus target files only.
2. **Load One Reference:** Read the selected playbook file and fill its compact request brief (baseline, invariants, stop conditions, rollback).
3. **Approval Gate:** Present the concrete step-by-step plan (or instantiate `docs/prp/0000-template.md` for large work) and obtain explicit user approval before editing code.
4. **Isolate & Execute Atomically:** Create/use an isolated worktree via `.agents/skills/worktree-task/SKILL.md`. Keep structural refactors, optimizations, and behavioral edits in separate atomic Conventional Commits.
5. **ADR Check:** If boundaries, architecture, or stack dependencies change permanently, record an ADR via `.agents/skills/write-adr/SKILL.md`.
6. **Verify (3-Layer Gate):** Run `.agents/skills/audit-and-verify/SKILL.md` (L1 scripts + tests/benchmarks, L2 fresh-context `auditor` including `GPL-3.0-or-later` check, L3 human sign-off).

## Exit Criteria

- [ ] Baseline metrics or characterization tests recorded before edits.
- [ ] Security invariants and `GPL-3.0-or-later` compatibility preserved.
- [ ] L1 checks/benchmarks and L2 `auditor` passed (`0` Blockers).
- [ ] `docs/task_on_hand.md` and `docs/development_log.md` synced cleanly.
