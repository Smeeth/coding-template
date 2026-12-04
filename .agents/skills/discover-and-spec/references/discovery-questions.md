# Discovery Question Bank (Reference)

Ask only unanswered questions; skip anything already settled in `docs/`.

## 1. Goal, Scope & Non-Goals

- What exact problem is solved and what objective output proves success?
- What is explicitly **out of scope** for this iteration?
- Which components, interfaces, or callers are affected?

## 2. Security, Threat Model & Licensing (Priority 1)

- What untrusted data crosses trust boundaries (CLI, files, env, network)?
- What auth, permission, or least-privilege constraints apply?
- Which invalid/abuse inputs must hard-fail (traversal, injection, oversize, SSRF)?
- Are all proposed dependencies/assets compatible with `GPL-3.0-or-later`?

## 3. Performance & Runtime (Priority 2)

- What data volume, latency, or resource ceilings apply?
- Must execution be deterministic, idempotent, or offline-capable?
- Which target OS/runtimes must pass (WSL2/Linux, Windows PowerShell 7+, CI)?

## 4. Usability & Verification (Priority 3)

- What CLI/API contract and error format are expected?
- Which automated checks prove every acceptance criterion?
- Are backward-compatibility or migration constraints required?
