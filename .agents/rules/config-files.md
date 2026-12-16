---
trigger: glob
globs: "**/*.yaml, **/*.yml, **/*.json, **/*.toml, **/Dockerfile*, **/Containerfile*, *.yaml, *.yml, *.json, *.toml, Dockerfile*, Containerfile*"
description: Enforces formatting, SHA/digest pinning, non-root containers, and secret-free config files.
---

# Config & Container Hygiene

1. **Format:** Prefer `.yaml` over `.yml`. Use UTF-8, LF, 2-space indent, zero tabs. Keep JSON strictly RFC-8259 compliant.
2. **Deterministic Pinning:** Never use `:latest`, `-latest`, or floating `main`/`master` refs in containers, CI actions, or pre-commit hooks. Pin immutable commit SHAs and `@sha256` digests.
3. **Security Defaults:** Zero plaintext secrets in config files. Containers must use minimal bases and run non-root. CI workflows must set `permissions: contents: read`.
4. **Validation:** Pass `scripts/verify.*` before committing.
