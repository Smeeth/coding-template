---
trigger: always_on
description: Enforces zero-secret hygiene, validation, least-privilege, SPDX headers, GPL-3.0-or-later gate, and hooks.
---

# Security, Secrets & License Hygiene

1. **Zero Secrets:** Never hardcode, log, or commit secrets or real `.env` files; keep `CHANGE_ME_*` placeholders in `.env.example`.
2. **Validation & Least-Privilege:** Validate untrusted inputs (traversal, injection, SSRF); enforce minimal rights (`permissions: contents: read`, non-root containers).
3. **No Destructive Ops:** Never run `rm -rf`, `git reset --hard`, `git clean -fd`, or `git push --force` without explicit approval; `.agents/hooks.json` enforces `scripts/agent-guard.py` deterministically.
4. **3-Line SPDX Header:** Start source/script files (after shebang/`#Requires`) with relative path, one-line purpose, and `SPDX-License-Identifier: GPL-3.0-or-later`.
5. **License Gate (`GPL-3.0-or-later`):** Proprietary, SSPL, and `GPL-2.0-only` dependencies or assets are **Blockers**.
