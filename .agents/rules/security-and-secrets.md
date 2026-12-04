---
trigger: always_on
description: Enforces zero-secret hygiene, input validation, least-privilege, destructive command blocks, 3-line SPDX headers, and GPL-3.0-or-later license checks. Do not waive for local scripts or tests.
---

# Security, Secrets & License Hygiene

1. **Zero Secrets:** Never hardcode, log, echo, or commit credentials, API keys, tokens, private keys, certificates, or real `.env` files. Keep only `CHANGE_ME_*` placeholders in `.env.example`. Refer to secrets solely by variable name.
2. **Validation & Least-Privilege:** Treat all external inputs (CLI args, env vars, files, network payloads) as untrusted; validate type, length, range, and path bounds (prevent traversal, injection, SSRF). Grant minimal rights everywhere (`permissions: contents: read`, non-root containers).
3. **No Destructive Commands:** Never run `rm -rf`, `git reset --hard`, `git checkout --`, `git restore`, `git clean -fd`, `git push --force`, DB drops, or out-of-workspace permission changes without explicit user approval. Prefer dry-runs and read-only checks first.
4. **3-Line File Header:** Start every source/script file supporting comments (immediately after shebang or `#Requires`) with:
   1. Relative path from repo root (e.g., `scripts/verify.sh`)
   2. One-line purpose
   3. `SPDX-License-Identifier: GPL-3.0-or-later`
5. **License Gate (`GPL-3.0-or-later`):** Audit all added dependencies, code snippets, and assets for `GPL-3.0-or-later` compatibility. Flag proprietary, SSPL, and `GPL-2.0-only` conflicts as **Blockers**.
