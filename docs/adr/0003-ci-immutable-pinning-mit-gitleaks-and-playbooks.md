# ADR-0003: Immutable CI Pinning, Unified MIT Gitleaks OCI Scan, Renovate & On-Demand Playbooks

- **Status:** `Accepted`
- **Date:** `2026-12-04`
- **Owners:** Template Architecture
- **Refs:** `docs/specs.md` (`SEC-001`, `SEC-002`, `SEC-003`, `FR-001`, `NFR-001`), `docs/adr/0002-dual-forge-cross-os-gplv3-token-efficiency.md`

## 1. Context

`gitleaks/gitleaks-action@v2.3.9` failed on GitHub Actions pushes containing the repository root commit (`fatal: ambiguous argument '<root>^..<head>'`), runs on deprecated Node 20, and uses a proprietary EULA requiring `GITLEAKS_LICENSE` for GitHub Organizations. Mutable action/image tags also leave CI exposed to tag-retargeting supply-chain attacks, while recurring engineering workflows (refactoring, performance investigation, legacy modernization) lacked structured on-demand templates.

## 2. Decision

1. **Unified MIT Gitleaks OCI Image on Both Forges:** Replace `gitleaks/gitleaks-action` on GitHub with the same MIT-licensed, digest-pinned OCI image used on Forgejo (`docker://ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f`), scanning full history via `git --config=.gitleaks.toml --redact --verbose` with `GIT_CONFIG_*` `safe.directory=*` to survive runner `HOME` overrides.
2. **Immutable SHA & Digest Pinning (Node 24 Ready):** Pin `actions/checkout` (GitHub and `code.forgejo.org`) by full 40-char commit SHA (`3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1`, Node 24) and align `.pre-commit-config.yaml` to Gitleaks `v8.30.1`.
3. **Dual-Forge Automated Pin Updates:** Ship `renovate.json` extending `config:best-practices` with `pre-commit` enabled and a regex `customManagers` rule (`git-tags`) for SHA-pinned full-URL Forgejo actions so commit SHAs, OCI digests, and pre-commit hooks update via reviewed PRs on both GitHub and Codeberg/Forgejo.
4. **On-Demand Engineering Playbooks Skill:** Add `.agents/skills/engineering-playbooks/SKILL.md` (`<= 100` lines) with three progressive references (`refactoring.md`, `performance-investigation.md`, `legacy-modernization.md`), adding zero bytes to `always_on` rules.

## 3. Rejected Alternatives

- **Upgrading to `gitleaks/gitleaks-action@v3`:** Migrates to Node 24, but retains the proprietary EULA/organization paywall (`SEC-003` conflict) and the root-commit `<base>^..<head>` push failure on fresh template forks.
- **Floating `@main` / `@master` or `:latest` refs:** Breaks reproducibility and allows compromised upstream commits to execute immediately inside CI runners (`SEC-002` violation).
- **Inlining playbook prompts into `AGENTS.md` or `always_on` rules:** Breaches `NFR-001` (`always_on <= 6,000` bytes) and dilutes persistent safety instructions.
- **Shipping both `renovate.json` and `.github/dependabot.yml`:** Risks duplicate update PRs on GitHub while Dependabot does not cover `.forgejo/workflows/` or `.pre-commit-config.yaml`.

## 4. Consequences

- **Security:** Eliminates proprietary CI action licensing conflicts, eliminates root-commit scan bypasses/failures, prevents tag-retargeting via SHA/digest pins, and removes Node 20 deprecation risk.
- **Performance:** Zero increase in `always_on` context footprint; `ghcr.io` avoids Docker Hub anonymous pull rate limits on hosted runners.
- **Usability:** Identical secret-scan behavior across GitHub and Codeberg, automated PRs for pin updates via Renovate, and reusable on-demand playbooks for refactoring, performance work, and modernization.
- **Trade-Offs:** Requires enabling the Renovate app/bot (or adding an optional GitHub-only `.github/dependabot.yml`) to receive automated pin-update PRs; `actions/checkout@v7.0.1` (`3d3c42e5aac5ba805825da76410c181273ba90b1`, verified on `code.forgejo.org/actions/checkout`) requires Node 24 on both hosted (`codeberg-small`) and self-hosted Forgejo runners (verify on first Codeberg CI run).
