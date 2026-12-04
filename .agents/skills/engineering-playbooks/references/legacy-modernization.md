# Legacy Modernization Playbook

Use for incremental upgrades of legacy modules, deprecated runtimes, or outdated dependencies. Prefer Strangler-Fig and seam-by-seam cutovers over risky big-bang rewrites.

## 1. Discovery & Risk Triage

- **Boundary Inventory:** Map callers, persisted state/schemas, external integrations, and hidden coupling before touching code.
- **Dependency & License Gate:** Audit every replacement library, tool, or container image for `GPL-3.0-or-later` compatibility (flag proprietary, SSPL, and `GPL-2.0-only` as **Blockers**) and pin immutable versions/digests.
- **Threat Review:** Check whether deprecated dependencies carry known CVEs or weak defaults; harden boundaries during migration (`Security > Performance > Usability`).

## 2. Execution Steps

1. **Record ADR First:** For runtime, framework, or persistent boundary changes, create a sequential ADR via `.agents/skills/write-adr/SKILL.md` with rejected alternatives and rollback trade-offs.
2. **Build Characterization Harness:** Lock observable legacy behavior with automated tests covering both happy paths and failure modes.
3. **Introduce Seam / Adapter:** Isolate the legacy component behind a narrow interface so old and new paths can be swapped cleanly.
4. **Migrate Incrementally:** Replace one vertical slice at a time in atomic commits; keep every commit shippable and passing L1 verification.
5. **Retire Legacy Path:** Remove obsolete code, flags, and dependencies only after parity is verified; document migration notes in `docs/specs.md` / `CHANGELOG.md`.

## 3. Compact Task Brief Template

```text
Playbook: Legacy Modernization
Legacy Component & Driver: <module/runtime + EOL/CVE/debt reason>
Replacement & License Check: <target + verified GPL-3.0-or-later compatibility>
Seam / Cutover Strategy: <Strangler-Fig / adapter / phased slices>
Characterization Tests: <parity suite verifying old vs new>
ADR Ref: <docs/adr/NNNN-*.md>
Rollback Plan: <feature toggle / revert steps / state compatibility>
```

## 4. Exit Checklist

- [ ] Sequential ADR written if architecture, runtime, or stack changed.
- [ ] Replacement dependencies verified `GPL-3.0-or-later` compatible and pinned.
- [ ] Parity tests pass and explicit rollback path is documented.
- [ ] L1 verify + L2 `auditor` report `0` Blockers.
