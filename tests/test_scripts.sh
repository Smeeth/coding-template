#!/usr/bin/env bash
# tests/test_scripts.sh
# Self-tests for scripts/worktree.sh, scripts/verify.sh, and scripts/agent-guard.py.
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)"

PASS_COUNT=0
FAIL_COUNT=0
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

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

PY_BIN="$(find_python)" || {
  printf '[FAIL] Python 3 is required to run tests/test_scripts.sh\n' >&2
  exit 1
}

assert_ok() {
  local desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf '[PASS] %s\n' "$desc"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf '[FAIL] %s (expected exit 0)\n' "$desc" >&2
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

assert_fail() {
  local desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf '[FAIL] %s (expected non-zero exit)\n' "$desc" >&2
    FAIL_COUNT=$((FAIL_COUNT + 1))
  else
    printf '[PASS] %s\n' "$desc"
    PASS_COUNT=$((PASS_COUNT + 1))
  fi
}

assert_guard_decision() {
  local desc="$1"
  local expected="$2"
  local json_input="$3"
  local out decision rc=0

  out="$(printf '%s' "$json_input" | "$PY_BIN" "$REPO_ROOT/scripts/agent-guard.py")" || rc=$?
  decision="$("$PY_BIN" -c 'import json, sys; print(json.loads(sys.argv[1]).get("decision", ""))' "$out" 2>/dev/null || true)"

  if [[ "$rc" -eq 0 && "$decision" == "$expected" ]]; then
    printf '[PASS] %s (decision=%s)\n' "$desc" "$decision"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    printf "[FAIL] %s (rc=%d decision='%s' expected='%s' raw='%s')\n" "$desc" "$rc" "$decision" "$expected" "$out" >&2
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

# Build isolated fixture Git repository
FIXTURE="$TMP_DIR/repo"
mkdir -p "$FIXTURE/scripts" "$FIXTURE/.agents"
cp "$REPO_ROOT/scripts/verify.sh" "$REPO_ROOT/scripts/worktree.sh" "$REPO_ROOT/scripts/agent-guard.py" "$REPO_ROOT/scripts/check-ci.py" "$FIXTURE/scripts/"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/.gitleaks.toml" "$REPO_ROOT/.env.example" "$FIXTURE/"
cp "$REPO_ROOT/.agents/hooks.json" "$FIXTURE/.agents/"

cat > "$FIXTURE/AGENTS.md" <<'EOF'
# Fixture AGENTS.md

Minimal fixture for self-tests.
EOF

cat > "$FIXTURE/.gitignore" <<'EOF'
node_modules/
.worktrees/
EOF

git -C "$FIXTURE" init -b main >/dev/null 2>&1
git -C "$FIXTURE" config user.email "test@example.invalid"
git -C "$FIXTURE" config user.name "Template Test"
git -C "$FIXTURE" add -A
git -C "$FIXTURE" commit -m "chore: fixture baseline" >/dev/null 2>&1

cd "$FIXTURE"

# 1. worktree.sh security & lifecycle tests
assert_fail "worktree.sh rejects '..' traversal" "$FIXTURE/scripts/worktree.sh" create "../escape"
assert_fail "worktree.sh rejects '/' in task name" "$FIXTURE/scripts/worktree.sh" create "foo/bar"
assert_fail "worktree.sh rejects leading '-' branch" "$FIXTURE/scripts/worktree.sh" create "oktask" "-orphan"
assert_fail "worktree.sh rejects leading '-' base ref" "$FIXTURE/scripts/worktree.sh" create "oktask" "feat/ok" "--all"
assert_ok   "worktree.sh create succeeds" "$FIXTURE/scripts/worktree.sh" create "oktask" "feat/ok" "main"
assert_ok   "worktree.sh creates inside fixture only" test -d "$FIXTURE/.worktrees/oktask"
assert_ok   "worktree.sh status succeeds" "$FIXTURE/scripts/worktree.sh" status "oktask"
assert_ok   "worktree.sh list succeeds" "$FIXTURE/scripts/worktree.sh" list
assert_ok   "worktree.sh remove succeeds" "$FIXTURE/scripts/worktree.sh" remove "oktask"

# 2. verify.sh baseline + gitignore + injection + negative tests
mkdir -p "$FIXTURE/node_modules"
printf '{invalid json :latest\n' > "$FIXTURE/node_modules/bad.json"

MARKER_FILE="$TMP_DIR/pwned_marker"
printf "key: value\n" > "$FIXTURE/quote'test.yaml"
assert_ok "verify.sh passes clean fixture (ignores node_modules and safely parses quote'test.yaml)" \
  "$FIXTURE/scripts/verify.sh" --gitleaks-external
if [[ -e "$MARKER_FILE" ]]; then
  printf '[FAIL] Injection marker file created unexpectedly\n' >&2
  FAIL_COUNT=$((FAIL_COUNT + 1))
else
  printf '[PASS] No code injection via quoted filename\n'
  PASS_COUNT=$((PASS_COUNT + 1))
fi
rm -f "$FIXTURE/quote'test.yaml"

# Subdir .env tracked
mkdir -p "$FIXTURE/subdir"
printf 'SECRET=1\n' > "$FIXTURE/subdir/.env"
git -C "$FIXTURE" add -f "subdir/.env"
assert_fail "verify.sh fails when subdir/.env is tracked" "$FIXTURE/scripts/verify.sh" --gitleaks-external
git -C "$FIXTURE" reset -q HEAD -- "subdir/.env"
rm -rf "$FIXTURE/subdir"

# Unpinned :latest in YAML
printf 'image: alpine:latest\n' > "$FIXTURE/bad.yaml"
assert_fail "verify.sh fails on :latest in YAML" "$FIXTURE/scripts/verify.sh" --gitleaks-external
rm -f "$FIXTURE/bad.yaml"

# Floating @main and missing permissions in workflow
mkdir -p "$FIXTURE/.github/workflows"
cat > "$FIXTURE/.github/workflows/bad.yaml" <<'EOF'
name: Bad
on: [push]
jobs:
  build:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@main
EOF
assert_fail "verify.sh fails on floating @main and missing permissions in workflow" "$FIXTURE/scripts/verify.sh" --gitleaks-external
rm -rf "$FIXTURE/.github"

# Tampered LICENSE
cp "$FIXTURE/LICENSE" "$TMP_DIR/LICENSE.orig"
printf 'X' >> "$FIXTURE/LICENSE"
assert_fail "verify.sh fails when LICENSE is modified" "$FIXTURE/scripts/verify.sh" --gitleaks-external
mv "$TMP_DIR/LICENSE.orig" "$FIXTURE/LICENSE"

# Missing SPDX header on script
printf '#!/usr/bin/env bash\necho hi\n' > "$FIXTURE/scripts/no_spdx.sh"
assert_fail "verify.sh fails when script lacks 3-line SPDX header" "$FIXTURE/scripts/verify.sh" --gitleaks-external
rm -f "$FIXTURE/scripts/no_spdx.sh"

# USAGE.md <-> ANLEITUNG.md parity and SHA-256 drift tests
cat > "$FIXTURE/USAGE.md" <<'EOF'
# Guide

> [DE](./ANLEITUNG.md)

```sh
echo ok
```
EOF
U_SHA="$("$PY_BIN" -c 'import hashlib, pathlib, sys; print(hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest())' "$FIXTURE/USAGE.md")"
cat > "$FIXTURE/ANLEITUNG.md" <<EOF
# Anleitung

> [EN](./USAGE.md)

\`\`\`sh
echo ok
\`\`\`

[//]: # (usage-sha256: $U_SHA)
EOF
assert_ok "verify.sh passes synced USAGE.md and ANLEITUNG.md" "$FIXTURE/scripts/verify.sh" --gitleaks-external

printf '\nDrift\n' >> "$FIXTURE/USAGE.md"
assert_fail "verify.sh fails on 1-line USAGE.md drift" "$FIXTURE/scripts/verify.sh" --gitleaks-external

U_SHA2="$("$PY_BIN" -c 'import hashlib, pathlib, sys; print(hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest())' "$FIXTURE/USAGE.md")"
cat > "$FIXTURE/ANLEITUNG.md" <<EOF
## Falsche Ebene

> [EN](./USAGE.md)

\`\`\`sh
echo ok
\`\`\`

[//]: # (usage-sha256: $U_SHA2)
EOF
assert_fail "verify.sh fails on heading parity mismatch even if hash updated" "$FIXTURE/scripts/verify.sh" --gitleaks-external
rm -f "$FIXTURE/USAGE.md" "$FIXTURE/ANLEITUNG.md"

# check-ci.py CLI smoke test
assert_ok "check-ci.py --help exits 0" "$PY_BIN" "$FIXTURE/scripts/check-ci.py" --help

# 3. agent-guard.py deterministic hook tests
assert_guard_decision "agent-guard denies rm -rf" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"rm -rf /tmp/foo\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies rm -Rf" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"rm -Rf /tmp/foo\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies split rm -r -f" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"rm -r -f /tmp/foo\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies git push --force" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git push --force origin main\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies chained git push -f; echo hi" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git push -f; echo hi\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies git checkout -f" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git checkout -f\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies gh auth token" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"gh auth token\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies gh pr merge 1" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"gh pr merge 1\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies gh api --method=POST" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"gh api repos/a/b --method=POST\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies chained gh api -f before GET" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"gh api repos/a/b -f k=v; gh api repos/a/b -X GET\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies cat .env" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"cat .env\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies Get-Content .env" "deny" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"Get-Content .env\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard allows cat .env.example" "allow" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"cat .env.example\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard allows python ./scripts/check-ci.py" "allow" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"python ./scripts/check-ci.py --limit 1\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard asks on direct git commit on main" "force_ask" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git commit -m test\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard fails closed (force_ask) when git commit target dir is not a repo" "force_ask" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git commit -m test\"}},\"cwd\":\"$TMP_DIR\"}"
assert_guard_decision "agent-guard allows git status" "allow" \
  "{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git status\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies read_file on backend/.env" "deny" \
  "{\"toolCall\":{\"name\":\"read_file\",\"args\":{\"Path\":\"$FIXTURE/backend/.env\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies uppercase .ENV" "deny" \
  "{\"toolCall\":{\"name\":\"read_file\",\"args\":{\"Path\":\"$FIXTURE/backend/.ENV\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard denies read_file on keys/id_rsa" "deny" \
  "{\"toolCall\":{\"name\":\"read_file\",\"args\":{\"Path\":\"$FIXTURE/keys/id_rsa\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard allows read_file on .env.example" "allow" \
  "{\"toolCall\":{\"name\":\"read_file\",\"args\":{\"Path\":\"$FIXTURE/.env.example\"}},\"cwd\":\"$FIXTURE\"}"
assert_guard_decision "agent-guard fails closed (force_ask) on malformed JSON" "force_ask" \
  "{not-valid-json"

# Verify hooks.json relative path from .agents/ CWD
assert_ok "hooks.json relative ../scripts/agent-guard.py works from .agents/ CWD" \
  bash -c "cd '$FIXTURE/.agents' && printf '%s' '{\"toolCall\":{\"name\":\"run_command\",\"args\":{\"CommandLine\":\"git status\"}},\"cwd\":\"$FIXTURE\"}' | '$PY_BIN' ../scripts/agent-guard.py | grep -q '\"allow\"'"

printf '\n[SUMMARY] Passed: %d, Failed: %d\n' "$PASS_COUNT" "$FAIL_COUNT"
[[ "$FAIL_COUNT" -eq 0 ]]
