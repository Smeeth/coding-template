#!/usr/bin/env bash
# scripts/verify.sh
# Run Layer-1 verification checks (secrets, syntax, license, project hooks).
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

# Resolve repository root regardless of caller CWD
if REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  cd "$REPO_ROOT"
else
  SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
  REPO_ROOT="$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)"
  cd "$REPO_ROOT"
fi

FAILURES=0

log_info() { printf '[INFO] %s\n' "$1"; }
log_pass() { printf '[PASS] %s\n' "$1"; }
log_warn() { printf '[WARN] %s\n' "$1"; }
log_fail() {
  printf '[FAIL] %s\n' "$1" >&2
  FAILURES=$((FAILURES + 1))
}

find_python() {
  local candidate
  for candidate in python3 python; do
    if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c "import sys" >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

# 1. Forbidden tracked secret files
check_tracked_secrets() {
  if ! command -v git >/dev/null 2>&1 || ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_warn "Git unavailable — skipped tracked secret-file check."
    return 0
  fi

  local forbidden
  forbidden="$(git ls-files | awk '
    /^\.env$/ ||
    (/^\.env\./ && $0 != ".env.example") ||
    /\.(pem|key|p12|pfx|jks|keystore)$/ ||
    /(^|\/)(id_rsa|id_ed25519)$/ { print }
  ')"

  if [[ -n "$forbidden" ]]; then
    log_fail "Forbidden secret or .env files tracked in Git:"
    printf '%s\n' "$forbidden" >&2
  else
    log_pass "No forbidden .env or private-key files tracked in Git."
  fi
}

# 2. Merge-conflict markers across working tree on disk
check_merge_markers() {
  local marker_pattern='^(<<<<<<< |=======$|>>>>>>> )'
  local hits=''

  if command -v grep >/dev/null 2>&1; then
    hits="$(grep -rnIE \
      --exclude-dir=.git \
      --exclude-dir=.worktrees \
      --exclude='verify.sh' \
      --exclude='verify.ps1' \
      "$marker_pattern" . 2>/dev/null || true)"
  fi

  if [[ -n "$hits" ]]; then
    log_fail "Merge-conflict markers detected:"
    printf '%s\n' "$hits" >&2
  else
    log_pass "No merge-conflict markers detected."
  fi
}

# 3. Secret scanning (Gitleaks if available + private-key header fallback)
check_secret_scan() {
  if command -v gitleaks >/dev/null 2>&1; then
    if gitleaks detect --source . --config .gitleaks.toml --no-git --redact >/dev/null 2>&1; then
      log_pass "Gitleaks secret scan passed."
    else
      log_fail "Gitleaks detected potential secrets. Inspect with: gitleaks detect --source . --config .gitleaks.toml --no-git --redact"
    fi
  else
    log_warn "gitleaks not installed — running private-key header fallback scan."
    local key_pattern='-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----'
    local hits=''
    hits="$(grep -rnIE \
      --exclude-dir=.git \
      --exclude-dir=.worktrees \
      --exclude='verify.sh' \
      --exclude='verify.ps1' \
      --exclude='.gitleaks.toml' \
      "$key_pattern" . 2>/dev/null || true)"
    if [[ -n "$hits" ]]; then
      log_fail "Potential private-key header detected:"
      printf '%s\n' "$hits" >&2
    else
      log_pass "Fallback private-key header check passed."
    fi
  fi
}

# 4. Script syntax checks (bash + optional shellcheck + optional pwsh AST)
check_scripts() {
  local err=0
  local f

  for f in scripts/*.sh; do
    [[ -f "$f" ]] || continue
    if ! bash -n "$f" 2>/dev/null; then
      log_fail "Bash syntax error in $f"
      err=1
    fi
    if command -v shellcheck >/dev/null 2>&1; then
      if ! shellcheck -s bash "$f" >/dev/null 2>&1; then
        log_fail "shellcheck reported issues in $f"
        err=1
      fi
    fi
  done

  if command -v pwsh >/dev/null 2>&1; then
    for f in scripts/*.ps1; do
      [[ -f "$f" ]] || continue
      if ! pwsh -NoProfile -NonInteractive -Command "\$e = \$null; [void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path '$f'), [ref]\$null, [ref]\$e); if (\$e.Count -gt 0) { \$e | ForEach-Object { [Console]::Error.WriteLine(\$_.Message) }; exit 1 }" >/dev/null 2>&1; then
        log_fail "PowerShell syntax error in $f"
        err=1
      fi
    done
  fi

  if [[ "$err" -eq 0 ]]; then
    log_pass "Script syntax checks passed."
  fi
}

# 5. Config syntax & deterministic pinning check (JSON / TOML / YAML)
check_config_syntax() {
  local py_bin
  if py_bin="$(find_python)"; then
    if "$py_bin" - <<'PYEOF'
import json
import pathlib
import sys

root = pathlib.Path(".")
errors = []

for path in sorted(root.rglob("*")):
    if not path.is_file():
        continue
    parts = set(path.parts)
    if ".git" in parts or ".worktrees" in parts:
        continue
    suffix = path.suffix.lower()
    if suffix == ".json":
        try:
            json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"JSON error in {path}: {exc}")
    elif suffix == ".toml":
        try:
            import tomllib
            tomllib.loads(path.read_text(encoding="utf-8"))
        except ModuleNotFoundError:
            pass
        except Exception as exc:
            errors.append(f"TOML error in {path}: {exc}")
    elif suffix in (".yaml", ".yml"):
        text = path.read_text(encoding="utf-8")
        if "\t" in text:
            errors.append(f"Tab indentation in YAML {path}")
        try:
            import yaml
            yaml.safe_load(text)
        except ModuleNotFoundError:
            pass
        except Exception as exc:
            errors.append(f"YAML error in {path}: {exc}")

    if suffix in (".yaml", ".yml", ".json", ".toml") or path.name.startswith(("Dockerfile", "Containerfile")):
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            stripped = line.strip()
            if stripped and not stripped.startswith("#") and (":latest" in stripped or "-latest" in stripped):
                errors.append(f"Unpinned latest tag in {path}:{lineno}: {stripped}")

if errors:
    for err in errors:
        print(err, file=sys.stderr)
    sys.exit(1)
PYEOF
    then
      log_pass "Config syntax and version-pin checks passed."
    else
      log_fail "Config syntax or version-pin check failed."
    fi
  elif command -v jq >/dev/null 2>&1; then
    local jerr=0
    local jf
    for jf in .vscode/*.json; do
      [[ -f "$jf" ]] || continue
      if ! jq empty "$jf" >/dev/null 2>&1; then
        log_fail "JSON syntax error in $jf"
        jerr=1
      fi
    done
    if [[ "$jerr" -eq 0 ]]; then
      log_pass "JSON syntax checks via jq passed."
    fi
  else
    log_warn "Neither python3/python nor jq installed — skipped config syntax check."
  fi
}

# 6. Canonical GPLv3 LICENSE verification
check_license() {
  if [[ ! -f "LICENSE" ]]; then
    log_fail "LICENSE file missing."
    return 0
  fi

  local line_count byte_count
  line_count="$(wc -l < LICENSE | tr -d '[:space:]')"
  byte_count="$(wc -c < LICENSE | tr -d '[:space:]')"

  if [[ "$line_count" -ne 674 ]] || [[ "$byte_count" -lt 35000 ]]; then
    log_fail "LICENSE integrity check failed (lines=$line_count expected 674, bytes=$byte_count expected >=35000)."
    return 0
  fi

  if ! grep -q "GNU GENERAL PUBLIC LICENSE" LICENSE || ! grep -q "END OF TERMS AND CONDITIONS" LICENSE; then
    log_fail "LICENSE missing required canonical GPLv3 markers."
    return 0
  fi

  log_pass "Canonical GPLv3 LICENSE verified ($line_count lines, $byte_count bytes)."
}

# 7. Project-specific extension hooks (customize after fork)
run_project_linters() {
  # Example: ruff check . | eslint . | golangci-lint run | cargo clippy -- -D warnings
  log_info "Hook run_project_linters: no project linter configured yet."
}

run_project_tests() {
  # Example: pytest | npm test | go test ./... | cargo test
  log_info "Hook run_project_tests: no project test suite configured yet."
}

run_project_security_checks() {
  # Example: osv-scanner . | trivy fs . | cargo audit | semgrep --error
  log_info "Hook run_project_security_checks: no additional security scanner configured yet."
}

main() {
  log_info "Starting Layer-1 verification in: $REPO_ROOT"

  check_tracked_secrets
  check_merge_markers
  check_secret_scan
  check_scripts
  check_config_syntax
  check_license

  run_project_linters
  run_project_tests
  run_project_security_checks

  if [[ "$FAILURES" -gt 0 ]]; then
    printf '\n[RESULT] VERIFICATION FAILED (%d failure(s))\n' "$FAILURES" >&2
    exit 1
  fi

  printf '\n[RESULT] VERIFICATION PASSED (0 failures)\n'
}

main "$@"
