#!/usr/bin/env bash
# scripts/verify.sh
# Run Layer-1 verification checks (secrets, syntax, pinning, license, SPDX, NFR-001).
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

# Resolve repository root from script location (supports running from outside or inside worktrees)
SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)"
if REPO_ROOT="$(git -C "$PARENT_DIR" rev-parse --show-toplevel 2>/dev/null)"; then
  cd "$REPO_ROOT"
else
  REPO_ROOT="$PARENT_DIR"
  cd "$REPO_ROOT"
fi

STRICT=0
GITLEAKS_EXTERNAL=0
FAILURES=0

[[ "${VERIFY_STRICT:-0}" == "1" ]] && STRICT=1
[[ "${VERIFY_GITLEAKS_EXTERNAL:-0}" == "1" ]] && GITLEAKS_EXTERNAL=1

usage() {
  cat <<'EOF'
Usage: ./scripts/verify.sh [--strict] [--gitleaks-external] [--help]

Options:
  --strict             Fail when optional scanners/parsers (gitleaks, shellcheck, PyYAML, tomllib) are missing.
  --gitleaks-external  Skip local gitleaks run when CI runs an external Gitleaks step.
  --help               Show this help message.
EOF
}

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --strict) STRICT=1 ;;
    --gitleaks-external) GITLEAKS_EXTERNAL=1 ;;
    -h|--help) usage; exit 0 ;;
    *)
      printf '[FAIL] Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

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

declare -a WORKING_FILES=()
declare -a TEXT_FILES=()

is_binary_ext() {
  local lower="${1,,}"
  case "$lower" in
    *.png|*.jpg|*.jpeg|*.gif|*.webp|*.ico|*.pdf|*.zip|*.tar|*.gz|*.tgz|*.7z|*.woff|*.woff2|*.ttf|*.otf|*.exe|*.dll|*.so|*.dylib)
      return 0 ;;
    *)
      return 1 ;;
  esac
}

collect_working_files() {
  WORKING_FILES=()
  TEXT_FILES=()
  local path

  if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    while IFS= read -r -d '' path; do
      [[ "$path" == .worktrees/* || "$path" == .git/* ]] && continue
      [[ -f "$path" ]] || continue
      WORKING_FILES+=("$path")
      if ! is_binary_ext "$path"; then
        TEXT_FILES+=("$path")
      fi
    done < <(git ls-files -z -co --exclude-standard)
  else
    while IFS= read -r -d '' path; do
      path="${path#./}"
      [[ -f "$path" ]] || continue
      WORKING_FILES+=("$path")
      if ! is_binary_ext "$path"; then
        TEXT_FILES+=("$path")
      fi
    done < <(
      find . -type d \( -name .git -o -name .worktrees -o -name node_modules -o -name .venv -o -name venv -o -name target -o -name dist -o -name build -o -name __pycache__ -o -name .cache \) -prune \
        -o -type f -print0
    )
  fi
}

# 1. Forbidden tracked secret files (root and subdirectories)
check_tracked_secrets() {
  if ! command -v git >/dev/null 2>&1 || ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_warn "Git unavailable — skipped tracked secret-file check."
    return 0
  fi

  local forbidden
  forbidden="$(git ls-files | awk '
    /(^|\/)\.env$/ ||
    (/(^|\/)\.env\./ && $0 !~ /(^|\/)\.env\.example$/) ||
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

# 2. Merge-conflict markers across non-binary working files
check_merge_markers() {
  local marker_pattern='^(<<<<<<< |=======$|>>>>>>> )'
  local -a scan_files=()
  local f hits=''

  for f in "${TEXT_FILES[@]+"${TEXT_FILES[@]}"}"; do
    case "$f" in
      scripts/verify.sh|scripts/verify.ps1|tests/test_scripts.sh|tests/test_scripts.ps1) continue ;;
    esac
    scan_files+=("$f")
  done

  if [[ "${#scan_files[@]}" -gt 0 ]] && command -v grep >/dev/null 2>&1; then
    hits="$(printf '%s\0' "${scan_files[@]}" | xargs -0 grep -nIE "$marker_pattern" -- 2>/dev/null || true)"
  fi

  if [[ -n "$hits" ]]; then
    log_fail "Merge-conflict markers detected:"
    printf '%s\n' "$hits" >&2
  else
    log_pass "No merge-conflict markers detected."
  fi
}

# 3. Secret scanning (Gitleaks or strict fail / fallback regex scan)
check_secret_scan() {
  if [[ "$GITLEAKS_EXTERNAL" -eq 1 ]]; then
    log_pass "Gitleaks handled externally (CI secret-scan job)."
    return 0
  fi

  if command -v gitleaks >/dev/null 2>&1; then
    if gitleaks detect --source . --config .gitleaks.toml --no-git --redact >/dev/null 2>&1; then
      log_pass "Gitleaks secret scan passed."
    else
      log_fail "Gitleaks detected potential secrets. Inspect with: gitleaks detect --source . --config .gitleaks.toml --no-git --redact"
    fi
    return 0
  fi

  if [[ "$STRICT" -eq 1 ]]; then
    log_fail "gitleaks is required in --strict mode (install gitleaks or pass --gitleaks-external)."
    return 0
  fi

  log_warn "gitleaks not installed — running fallback secret-pattern scan."
  local secret_pattern='-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}'
  local -a scan_files=()
  local f hits=''

  for f in "${TEXT_FILES[@]+"${TEXT_FILES[@]}"}"; do
    case "$f" in
      scripts/verify.sh|scripts/verify.ps1|tests/test_scripts.sh|tests/test_scripts.ps1|.gitleaks.toml) continue ;;
    esac
    scan_files+=("$f")
  done

  if [[ "${#scan_files[@]}" -gt 0 ]] && command -v grep >/dev/null 2>&1; then
    hits="$(printf '%s\0' "${scan_files[@]}" | xargs -0 grep -nIE "$secret_pattern" -- 2>/dev/null || true)"
  fi

  if [[ -n "$hits" ]]; then
    log_fail "Potential secret or private-key pattern detected:"
    printf '%s\n' "$hits" >&2
  else
    log_pass "Fallback secret-pattern check passed."
  fi
}

# 4. Script syntax checks (bash + shellcheck + optional pwsh AST + Python compile)
check_scripts() {
  local err=0
  local missing_shellcheck=0
  local f py_bin='' sc_out='' pwsh_out=''
  py_bin="$(find_python || true)"

  for f in "${WORKING_FILES[@]+"${WORKING_FILES[@]}"}"; do
    case "$f" in
      scripts/*.sh|tests/*.sh)
        if ! bash -n "$f" 2>/dev/null; then
          log_fail "Bash syntax error in $f"
          err=1
        fi
        if command -v shellcheck >/dev/null 2>&1; then
          if ! sc_out="$(shellcheck -s bash "$f" 2>&1)"; then
            log_fail "shellcheck reported issues in $f"
            printf '%s\n' "$sc_out" >&2
            err=1
          fi
        else
          missing_shellcheck=1
        fi
        ;;
      scripts/*.ps1|tests/*.ps1)
        if command -v pwsh >/dev/null 2>&1; then
          if ! pwsh_out="$(PS_TARGET_FILE="$f" pwsh -NoProfile -NonInteractive -Command - 2>&1 <<'PSEOF'
$p = $env:PS_TARGET_FILE
$e = $null
[void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath $p).Path, [ref]$null, [ref]$e)
if ($e.Count -gt 0) {
  $e | ForEach-Object { [Console]::Error.WriteLine($_.Message) }
  exit 1
}
PSEOF
          )"; then
            log_fail "PowerShell syntax error in $f"
            [[ -n "$pwsh_out" ]] && printf '%s\n' "$pwsh_out" >&2
            err=1
          fi
        fi
        ;;
      scripts/*.py|tests/*.py)
        if [[ -n "$py_bin" ]]; then
          if ! "$py_bin" -c 'import pathlib, sys; compile(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"), sys.argv[1], "exec")' "$f" 2>/dev/null; then
            log_fail "Python syntax error in $f"
            err=1
          fi
        elif [[ "$STRICT" -eq 1 ]]; then
          log_fail "Python required in --strict mode to syntax-check $f"
          err=1
        fi
        ;;
    esac
  done

  if [[ "$missing_shellcheck" -eq 1 ]]; then
    if [[ "$STRICT" -eq 1 ]]; then
      log_fail "shellcheck is required in --strict mode."
      err=1
    else
      log_warn "shellcheck not installed — skipped static shell lint."
    fi
  fi

  if [[ "$err" -eq 0 ]]; then
    log_pass "Script syntax checks passed."
  fi
}

# 5, 7, 8. Batch config syntax/pinning, SPDX 3-line headers, and NFR-001 token budgets
check_configs_spdx_and_budgets() {
  local py_bin
  if ! py_bin="$(find_python)"; then
    if [[ "$STRICT" -eq 1 ]]; then
      log_fail "Python 3 is required in --strict mode for config, SPDX, and NFR-001 checks."
    else
      log_warn "Python 3 not installed — skipped batch config, SPDX, and NFR-001 checks."
    fi
    return 0
  fi

  local py_script
  py_script=$(cat <<'PYEOF'
import hashlib
import json
import math
import pathlib
import re
import sys

strict = sys.argv[1] == "1"
raw_stdin = sys.stdin.buffer.read()
if raw_stdin.lstrip().startswith(b"["):
    paths = [p.replace("\\", "/") for p in json.loads(raw_stdin.decode("utf-8"))]
else:
    paths = [p.decode("utf-8").replace("\\", "/") for p in raw_stdin.split(b"\0") if p]

errors = []
warnings = []
infos = []

has_tomllib = False
try:
    import tomllib
    has_tomllib = True
except ModuleNotFoundError:
    pass

has_yaml = False
try:
    import yaml
    has_yaml = True
except ModuleNotFoundError:
    pass

need_toml = any(p.lower().endswith(".toml") for p in paths)
need_yaml = any(p.lower().endswith((".yaml", ".yml")) for p in paths)
if need_toml and not has_tomllib:
    msg = "tomllib unavailable — TOML validation skipped"
    (errors if strict else warnings).append(msg)
if need_yaml and not has_yaml:
    msg = "PyYAML not installed — YAML semantic parsing skipped"
    (errors if strict else warnings).append(msg)

sha40_re = re.compile(r"^[a-f0-9]{40}$")
sha256_re = re.compile(r"@sha256:[a-f0-9]{64}$")
uses_sha40_re = re.compile(r"@[a-f0-9]{40}$")
uses_line_re = re.compile(r"^\s*(?:-\s*)?uses\s*:\s*(.+)$")
rev_line_re = re.compile(r"^\s*rev\s*:\s*(.+)$")
user_root_re = re.compile(r"^\s*USER\s+root(?:\s|:|$)", re.IGNORECASE)
user_any_re = re.compile(r"^\s*USER\s+\S+", re.IGNORECASE)

for rel in sorted(paths):
    p = pathlib.Path(rel)
    if not p.is_file():
        continue
    suffix = p.suffix.lower()
    name = p.name

    try:
        text = p.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        continue

    if suffix == ".json":
        try:
            json.loads(text)
        except Exception as exc:
            errors.append(f"JSON error in {rel}: {exc}")
    elif suffix == ".toml" and has_tomllib:
        try:
            tomllib.loads(text)
        except Exception as exc:
            errors.append(f"TOML error in {rel}: {exc}")
    elif suffix in (".yaml", ".yml"):
        if "\t" in text:
            errors.append(f"Tab indentation in YAML: {rel}")
        if has_yaml:
            try:
                yaml.safe_load(text)
            except Exception as exc:
                errors.append(f"YAML error in {rel}: {exc}")

    if suffix in (".yaml", ".yml", ".toml") or name.startswith(("Dockerfile", "Containerfile")):
        for lineno, line in enumerate(text.splitlines(), 1):
            code = line.split("#", 1)[0].strip()
            if code and (":latest" in code or "-latest" in code):
                errors.append(f"Unpinned latest tag in {rel}:{lineno}: {code}")

    if rel.startswith((".github/workflows/", ".forgejo/workflows/")) and suffix in (".yaml", ".yml"):
        non_comment = [ln.split("#", 1)[0] for ln in text.splitlines() if ln.split("#", 1)[0].strip()]
        joined = "\n".join(non_comment)
        if not re.search(r"(?m)^\s*permissions\s*:", joined) or not re.search(r"(?m)^\s*contents\s*:\s*read\b", joined):
            errors.append(f"Workflow missing minimal 'permissions: contents: read' in {rel}")
        if re.search(r"write-all", joined):
            errors.append(f"Workflow uses forbidden 'write-all' permission in {rel}")
        for lineno, line in enumerate(text.splitlines(), 1):
            code = line.split("#", 1)[0].strip()
            m = uses_line_re.match(code)
            if not m:
                continue
            ref = m.group(1).strip().strip("\"'")
            if ref.startswith("docker://"):
                if not sha256_re.search(ref):
                    errors.append(f"Unpinned container ref in {rel}:{lineno}: {ref}")
            elif not uses_sha40_re.search(ref):
                errors.append(f"Unpinned action ref (require 40-char SHA) in {rel}:{lineno}: {ref}")

    if rel == ".pre-commit-config.yaml":
        for lineno, line in enumerate(text.splitlines(), 1):
            code = line.split("#", 1)[0].strip()
            m = rev_line_re.match(code)
            if not m:
                continue
            rev = m.group(1).strip().strip("\"'")
            if not sha40_re.match(rev):
                errors.append(f"Unpinned pre-commit rev (require 40-char SHA) in {rel}:{lineno}: {rev}")

    if name.startswith(("Dockerfile", "Containerfile")):
        has_user = False
        for lineno, line in enumerate(text.splitlines(), 1):
            if user_root_re.match(line):
                errors.append(f"Container runs as root in {rel}:{lineno}")
            if user_any_re.match(line) and not user_root_re.match(line):
                has_user = True
        if not has_user:
            errors.append(f"Container missing non-root USER directive in {rel}")

    if rel.startswith(("scripts/", "tests/")) and suffix in (".sh", ".ps1", ".py"):
        lines = text.splitlines()
        idx = 0
        if lines and (lines[0].startswith("#!") or lines[0].startswith("#Requires ")):
            idx = 1
        if len(lines) < idx + 3:
            errors.append(f"Missing 3-line SPDX header in {rel}")
        else:
            h1, h2, h3 = lines[idx], lines[idx + 1], lines[idx + 2]
            if h1 != f"# {rel}":
                errors.append(f"SPDX header line 1 mismatch in {rel}: got {h1!r}, expected {f'# {rel}'!r}")
            if not h2.startswith("# ") or len(h2.strip()) <= 2:
                errors.append(f"SPDX header line 2 (purpose) missing in {rel}")
            if h3 != "# SPDX-License-Identifier: GPL-3.0-or-later":
                errors.append(f"SPDX header line 3 mismatch in {rel}: got {h3!r}")

# NFR-001 checks
agents_md = pathlib.Path("AGENTS.md")
if not agents_md.is_file():
    errors.append("AGENTS.md is missing.")
else:
    atext = agents_md.read_text(encoding="utf-8")
    alines = atext.splitlines()
    if alines and alines[0].strip() == "---":
        errors.append("AGENTS.md must not have YAML frontmatter.")
    if len(alines) > 70:
        errors.append(f"AGENTS.md exceeds 70 lines ({len(alines)} lines).")

    always_bytes = agents_md.stat().st_size
    meta_bytes = 0

    def split_fm(md_text):
        m = re.match(r"\A---\r?\n(.*?)\r?\n---(?:\r?\n|\Z)", md_text, re.DOTALL)
        return m.group(1) if m else None

    for rfile in sorted(pathlib.Path(".agents/rules").glob("*.md")) if pathlib.Path(".agents/rules").is_dir() else []:
        rtext = rfile.read_text(encoding="utf-8")
        fm = split_fm(rtext)
        if fm and re.search(r"(?m)^trigger\s*:\s*always_on\s*$", fm):
            always_bytes += rfile.stat().st_size
        elif fm:
            meta_bytes += len(fm.encode("utf-8"))

    for sfile in sorted(pathlib.Path(".agents/skills").glob("*/SKILL.md")) if pathlib.Path(".agents/skills").is_dir() else []:
        stext = sfile.read_text(encoding="utf-8")
        slines = stext.splitlines()
        if len(slines) > 100:
            errors.append(f"{sfile.as_posix()} exceeds 100 lines ({len(slines)} lines).")
        fm = split_fm(stext)
        if fm:
            meta_bytes += len(fm.encode("utf-8"))

    for afile in sorted(pathlib.Path(".agents/agents").glob("**/agent.md")) if pathlib.Path(".agents/agents").is_dir() else []:
        fm = split_fm(afile.read_text(encoding="utf-8"))
        if fm:
            meta_bytes += len(fm.encode("utf-8"))

    always_tok = math.ceil(always_bytes / 4)
    meta_tok = math.ceil(meta_bytes / 4)
    infos.append(f"NFR-001 budgets: always_on={always_bytes} B (~{always_tok} tok, limit 6000 B); metadata={meta_bytes} B (~{meta_tok} tok, limit 4500 B); AGENTS.md={len(alines)} L.")
    if always_bytes > 6000:
        errors.append(f"always_on footprint exceeds 6000 B ({always_bytes} B).")
    if meta_bytes > 4500:
        errors.append(f"Frontmatter metadata exceeds 4500 B ({meta_bytes} B).")

# USAGE.md <-> ANLEITUNG.md parity & SHA-256 drift gate
usage_p = pathlib.Path("USAGE.md")
anleitung_p = pathlib.Path("ANLEITUNG.md")
if usage_p.is_file() != anleitung_p.is_file():
    errors.append("USAGE.md and ANLEITUNG.md must both exist together.")
elif usage_p.is_file() and anleitung_p.is_file():
    usage_bytes = usage_p.read_bytes()
    usage_sha = hashlib.sha256(usage_bytes).hexdigest()
    usage_text = usage_bytes.decode("utf-8")
    anleitung_text = anleitung_p.read_text(encoding="utf-8")

    sha_matches = re.findall(
        r"(?m)^\[//\]: # \(usage-sha256: ([a-f0-9]{64})\)\s*$",
        anleitung_text,
    )
    if not sha_matches:
        errors.append(
            f"ANLEITUNG.md missing '[//]: # (usage-sha256: {usage_sha})' sync marker."
        )
    elif sha_matches[-1] != usage_sha:
        errors.append(
            f"USAGE.md / ANLEITUNG.md drift: ANLEITUNG.md usage-sha256 is {sha_matches[-1]}, expected {usage_sha}."
        )

    def extract_md_structure(md_text):
        headings = []
        fences = []
        cli_blocks = []
        tables = []
        links = set()
        in_fence = False
        fence_lang = ""
        cur_cli = []
        cur_table_rows = 0

        for line in md_text.splitlines():
            if not in_fence:
                fm = re.match(r"^```([A-Za-z0-9_-]*)\s*$", line)
                if fm:
                    if cur_table_rows > 0:
                        tables.append(cur_table_rows)
                        cur_table_rows = 0
                    in_fence = True
                    fence_lang = fm.group(1).lower()
                    fences.append(fence_lang)
                    cur_cli = []
                    continue

                if re.match(r"^\s*\|.*\|\s*$", line):
                    cur_table_rows += 1
                elif cur_table_rows > 0:
                    tables.append(cur_table_rows)
                    cur_table_rows = 0

                hm = re.match(r"^(#{1,6})\s+", line)
                if hm:
                    headings.append(len(hm.group(1)))

                for lnk in re.findall(r"\[[^\]]+\]\((\./[^)#\s]+)", line):
                    if lnk in ("./USAGE.md", "./ANLEITUNG.md"):
                        links.add("<MUTUAL_GUIDE>")
                    else:
                        links.add(lnk)
            else:
                if re.match(r"^```\s*$", line):
                    in_fence = False
                    if fence_lang in ("sh", "bash", "powershell", "pwsh"):
                        cli_blocks.append(cur_cli)
                    fence_lang = ""
                    cur_cli = []
                elif fence_lang in ("sh", "bash", "powershell", "pwsh"):
                    stripped = line.strip()
                    if stripped and not stripped.startswith("#"):
                        cur_cli.append(stripped)

        if cur_table_rows > 0:
            tables.append(cur_table_rows)
        return headings, fences, cli_blocks, tables, sorted(links)

    u_struct = extract_md_structure(usage_text)
    a_struct = extract_md_structure(anleitung_text)
    labels = ("headings", "code-block languages", "CLI code blocks", "table row counts", "relative links")
    for label, u_val, a_val in zip(labels, u_struct, a_struct):
        if u_val != a_val:
            errors.append(
                f"USAGE.md / ANLEITUNG.md structural parity mismatch in {label}: USAGE={u_val!r} vs ANLEITUNG={a_val!r}"
            )

for w in warnings:
    print(f"WARN:{w}")
for i in infos:
    print(f"INFO:{i}")
for e in errors:
    print(f"ERR:{e}", file=sys.stderr)

sys.exit(1 if errors else 0)
PYEOF
)

  local out status=0
  if [[ "${#WORKING_FILES[@]}" -gt 0 ]]; then
    out="$(printf '%s\0' "${WORKING_FILES[@]}" | "$py_bin" -c "$py_script" "$STRICT")" || status=$?
  else
    out="$(printf '' | "$py_bin" -c "$py_script" "$STRICT")" || status=$?
  fi

  while IFS= read -r line; do
    case "$line" in
      WARN:*) log_warn "${line#WARN:}" ;;
      INFO:*) log_info "${line#INFO:}" ;;
    esac
  done <<< "$out"

  if [[ "$status" -eq 0 ]]; then
    log_pass "Config syntax, pinning, SPDX headers, and NFR-001 checks passed."
  else
    log_fail "Config syntax, pinning, SPDX header, or NFR-001 check failed."
  fi
}

# 6. Canonical GPLv3 LICENSE SHA-256 verification
check_license() {
  local expected_sha="3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
  if [[ ! -f "LICENSE" ]]; then
    log_fail "LICENSE file missing."
    return 0
  fi

  local actual_sha="" py_bin=""
  if command -v sha256sum >/dev/null 2>&1; then
    actual_sha="$(sha256sum LICENSE | awk '{print tolower($1)}')"
  elif command -v shasum >/dev/null 2>&1; then
    actual_sha="$(shasum -a 256 LICENSE | awk '{print tolower($1)}')"
  elif py_bin="$(find_python)"; then
    actual_sha="$("$py_bin" -c 'import hashlib, pathlib; print(hashlib.sha256(pathlib.Path("LICENSE").read_bytes()).hexdigest())')"
  else
    log_fail "No SHA-256 tool available to verify LICENSE integrity."
    return 0
  fi

  if [[ "$actual_sha" != "$expected_sha" ]]; then
    log_fail "LICENSE SHA-256 mismatch (got $actual_sha, expected $expected_sha)."
    return 0
  fi

  log_pass "Canonical GPLv3 LICENSE SHA-256 verified ($expected_sha)."
}

# 9. Project-specific extension hooks (customize after fork)
run_project_linters() {
  # Example: ruff check . | eslint . | golangci-lint run | cargo clippy -- -D warnings
  log_info "Hook run_project_linters: no project linter configured yet."
}

run_project_tests() {
  # Example: pytest | npm test | go test ./... | cargo test
  log_info "Hook run_project_tests: no project test suite configured yet."
}

run_project_security_checks() {
  # Example: reuse lint | osv-scanner . | trivy fs . | cargo deny check licenses
  log_info "Hook run_project_security_checks: no additional security scanner configured yet."
}

main() {
  log_info "Starting Layer-1 verification in: $REPO_ROOT (strict=$STRICT)"
  collect_working_files

  check_tracked_secrets
  check_merge_markers
  check_secret_scan
  check_scripts
  check_configs_spdx_and_budgets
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
