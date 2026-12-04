# Security Policy (`SECURITY.md`)

Security holds top priority: **`Security > Performance > Usability`**.

## 1. Reporting Vulnerabilities

> **Post-fork action:** Replace the placeholder contact below before publishing.

Do **not** open public issues or PRs for suspected vulnerabilities.

- **Private Channel:** `<Enable GitHub/Codeberg Private Vulnerability Reporting or replace security@example.invalid>`
- **Include:** Affected paths/components, minimal reproduction (no live secrets/PII), impact estimate, and optional fix.
- **Target Response:** Initial acknowledgement within 72 hours; coordinated fix and disclosure based on severity.

## 2. Enforced Repository Controls

- **Zero Secrets:** No plaintext credentials, tokens, keys, or real `.env` files. Enforced by `.gitignore`, `.gitleaks.toml`, `.pre-commit-config.yaml`, CI scans (`.github/workflows/ci.yaml`, `.forgejo/workflows/ci.yaml`), and `scripts/verify.*`.
- **Least-Privilege & Pinning:** CI runs with `permissions: contents: read`; containers run non-root; all actions/images/hooks are version-pinned (zero `:latest`).
- **Input Validation:** Scripts and code treat all external inputs as untrusted and reject path traversal, injection, and invalid bounds.
- **License Gate:** Dependencies and assets are audited for `GPL-3.0-or-later` compatibility; proprietary, SSPL, and `GPL-2.0-only` conflicts block merge.

## 3. Supported Versions

| Branch / Version | Security Support |
| :--- | :--- |
| `main` | Active |
| Older commits | Unsupported |
