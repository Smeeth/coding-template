# Layer-2 Audit Rubric (Reference)

Audit changes strictly in priority order: `Security > Performance > Usability`.

## 1. Security, Secrets & Licensing (Blocker)

- Plaintext credentials, tokens, private keys, internal URLs, or real `.env` files?
- Missing validation on external inputs (CLI, env, files, network) risking traversal, injection, or SSRF?
- Over-broad permissions in CI (`permissions`), containers (root user), or scripts?
- Unpinned `:latest` tags or floating `main`/`master` refs in configs/workflows?
- Any dependency, copied snippet, or asset incompatible with `GPL-3.0-or-later` (proprietary, SSPL, `GPL-2.0-only`, unlicensed)?

## 2. Spec & ADR Compliance (Blocker)

- Every acceptance criterion in `docs/specs.md` and active PRP met?
- Any violation of accepted `docs/adr/` decisions without a superseding ADR?
- Any unapproved scope creep or silent assumptions?

## 3. Correctness & Performance (Blocker or Warning)

- Logic bugs, unhandled errors, race conditions, unbounded memory/IO, or cross-OS breakage (WSL2 vs. PowerShell 7+)?

## 4. Hygiene & Docs Sync (Warning or Note)

- Missing 3-line SPDX header (`path`, `purpose`, `SPDX-License-Identifier: GPL-3.0-or-later`) on source/script files?
- Drift in `docs/specs.md`, `docs/task_on_hand.md` (must stay pruned), or `docs/development_log.md` (append-only, `<= 3` lines)?

## Severities

- **Blocker:** Security/secret/license conflict, spec/ADR break, broken core logic, or failed L1. Merge forbidden.
- **Warning:** Edge-case risk, missing corner-case test, perf weakness, or doc drift. Fix or justify.
- **Note:** Optional clarity or polish improvement.
