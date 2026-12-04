---
trigger: glob
globs: "*.yaml, *.yml, *.json, *.toml, Dockerfile*, Containerfile*"
description: Enforces formatting, pinned versions, non-root containers, and secret-free config files. Do not apply to prose Markdown documentation.
---

# Config & Container Hygiene

1. **Format:** Prefer `.yaml` over `.yml` unless tooling mandates `.yml`. Use UTF-8, LF, 2-space indent, zero tabs. Keep JSON strictly RFC-8259 compliant (no comments or trailing commas outside explicit JSONC configs).
2. **Deterministic Pinning:** Never use `:latest` tags or floating `main`/`master` refs in containers, CI actions, pre-commit hooks, or manifests. Pin explicit versions (prefer immutable SHA digests for production artifacts).
3. **Security Defaults:** Zero plaintext secrets in config files—reference env vars or secret stores. Containers (`Dockerfile*`, `Containerfile*`) must use minimal base images, clean caches, and run as non-root. CI workflows must set minimal permissions (`contents: read`).
4. **Validation:** Validate syntax via `scripts/verify.*` or `.pre-commit-config.yaml` before committing.
