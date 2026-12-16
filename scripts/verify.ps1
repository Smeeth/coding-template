#Requires -Version 7.0
# scripts/verify.ps1
# Run Layer-1 verification checks (secrets, syntax, pinning, license, SPDX, NFR-001).
# SPDX-License-Identifier: GPL-3.0-or-later

[CmdletBinding()]
param(
  [switch]$Strict,
  [switch]$GitleaksExternal
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($env:VERIFY_STRICT -eq '1') { $Strict = $true }
if ($env:VERIFY_GITLEAKS_EXTERNAL -eq '1') { $GitleaksExternal = $true }

$script:Failures = 0

function Write-Info([string]$Message) { Write-Output "[INFO] $Message" }
function Write-Pass([string]$Message) { Write-Output "[PASS] $Message" }
function Write-Warn([string]$Message) { Write-Output "[WARN] $Message" }
function Write-Fail([string]$Message) {
  [Console]::Error.WriteLine("[FAIL] $Message")
  $script:Failures++
}

function Resolve-RepoRoot {
  $parentDir = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
  if (Get-Command git -ErrorAction SilentlyContinue) {
    $gitRoot = & git -C $parentDir rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($gitRoot)) {
      return (Resolve-Path $gitRoot).Path
    }
  }
  return $parentDir
}

function Test-BinaryExtension([string]$PathValue) {
  $ext = [System.IO.Path]::GetExtension($PathValue).ToLowerInvariant()
  $binaryExts = @('.png', '.jpg', '.jpeg', '.gif', '.webp', '.ico', '.pdf', '.zip', '.tar', '.gz', '.tgz', '.7z', '.woff', '.woff2', '.ttf', '.otf', '.exe', '.dll', '.so', '.dylib')
  return ($binaryExts -contains $ext)
}

function Get-WorkingFileList([string]$Root) {
  $excludedDirs = @('.git', '.worktrees', 'node_modules', '.venv', 'venv', 'target', 'dist', 'build', '__pycache__', '.cache')
  $relPaths = [System.Collections.Generic.List[string]]::new()

  if ((Get-Command git -ErrorAction SilentlyContinue)) {
    & git rev-parse --is-inside-work-tree 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
      $lines = & git -c core.quotepath=false ls-files -co --exclude-standard 2>$null
      if ($LASTEXITCODE -eq 0) {
        foreach ($entry in @($lines)) {
          if ([string]::IsNullOrWhiteSpace($entry)) { continue }
          $norm = $entry -replace '\\', '/'
          if ($norm.StartsWith('.worktrees/') -or $norm.StartsWith('.git/')) { continue }
          $full = Join-Path $Root ($norm -replace '/', [System.IO.Path]::DirectorySeparatorChar)
          if (Test-Path -LiteralPath $full -PathType Leaf) {
            $relPaths.Add($norm)
          }
        }
        return $relPaths.ToArray()
      }
    }
  }

  Get-ChildItem -Path $Root -Recurse -File -Force | ForEach-Object {
    $rel = ([System.IO.Path]::GetRelativePath($Root, $_.FullName)) -replace '\\', '/'
    $segments = $rel -split '/'
    foreach ($d in $excludedDirs) {
      if ($segments -contains $d) { return }
    }
    $relPaths.Add($rel)
  }

  return $relPaths.ToArray()
}

function Find-Python {
  foreach ($candidate in @('python3', 'python')) {
    $cmd = Get-Command $candidate -ErrorAction SilentlyContinue
    if ($cmd) {
      & $cmd.Source -c 'import sys' 2>$null | Out-Null
      if ($LASTEXITCODE -eq 0) { return $cmd.Source }
    }
  }
  return $null
}

# 1. Forbidden tracked secret files (root and subdirectories)
function Test-TrackedSecrets {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Warn 'Git unavailable — skipped tracked secret-file check.'
    return
  }

  $tracked = & git ls-files 2>$null
  if ($LASTEXITCODE -ne 0) {
    Write-Warn 'Not inside a Git worktree — skipped tracked secret-file check.'
    return
  }

  $forbidden = @($tracked | Where-Object {
    $_ -match '(^|/)\.env$' -or
    ($_ -match '(^|/)\.env\.' -and $_ -notmatch '(^|/)\.env\.example$') -or
    $_ -match '\.(pem|key|p12|pfx|jks|keystore)$' -or
    $_ -match '(^|/)(id_rsa|id_ed25519)$'
  })

  if ($forbidden.Count -gt 0) {
    Write-Fail "Forbidden secret or .env files tracked in Git: $($forbidden -join ', ')"
  } else {
    Write-Pass 'No forbidden .env or private-key files tracked in Git.'
  }
}

# 2. Merge-conflict markers across non-binary working files
function Test-MergeMarkers([string]$Root, [string[]]$TextFiles) {
  $pattern = '^(<<<<<<< |=======$|>>>>>>> )'
  $hits = [System.Collections.Generic.List[string]]::new()

  foreach ($rel in $TextFiles) {
    if ($rel -in @('scripts/verify.sh', 'scripts/verify.ps1', 'tests/test_scripts.sh', 'tests/test_scripts.ps1')) { continue }
    $full = Join-Path $Root ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $lineNo = 0
    foreach ($line in [System.IO.File]::ReadLines($full)) {
      $lineNo++
      if ($line -match $pattern) {
        $hits.Add("${rel}:${lineNo}")
      }
    }
  }

  if ($hits.Count -gt 0) {
    Write-Fail "Merge-conflict markers detected: $($hits -join ', ')"
  } else {
    Write-Pass 'No merge-conflict markers detected.'
  }
}

# 3. Secret scanning (Gitleaks or strict fail / fallback regex scan)
function Test-SecretScan([string]$Root, [string[]]$TextFiles) {
  if ($GitleaksExternal) {
    Write-Pass 'Gitleaks handled externally (CI secret-scan job).'
    return
  }

  if (Get-Command gitleaks -ErrorAction SilentlyContinue) {
    & gitleaks detect --source . --config .gitleaks.toml --no-git --redact 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
      Write-Pass 'Gitleaks secret scan passed.'
    } else {
      Write-Fail 'Gitleaks detected potential secrets. Inspect with: gitleaks detect --source . --config .gitleaks.toml --no-git --redact'
    }
    return
  }

  if ($Strict) {
    Write-Fail 'gitleaks is required in -Strict mode (install gitleaks or pass -GitleaksExternal).'
    return
  }

  Write-Warn 'gitleaks not installed — running fallback secret-pattern scan.'
  $secretPattern = '-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}'
  $hits = [System.Collections.Generic.List[string]]::new()

  foreach ($rel in $TextFiles) {
    if ($rel -in @('scripts/verify.sh', 'scripts/verify.ps1', 'tests/test_scripts.sh', 'tests/test_scripts.ps1', '.gitleaks.toml')) { continue }
    $full = Join-Path $Root ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $lineNo = 0
    foreach ($line in [System.IO.File]::ReadLines($full)) {
      $lineNo++
      if ($line -match $secretPattern) {
        $hits.Add("${rel}:${lineNo}")
      }
    }
  }

  if ($hits.Count -gt 0) {
    Write-Fail "Potential secret or private-key pattern detected: $($hits -join ', ')"
  } else {
    Write-Pass 'Fallback secret-pattern check passed.'
  }
}

# 4. Script syntax checks (PowerShell AST + bash -n + optional shellcheck + Python compile)
function Test-Scripts([string]$Root, [string[]]$WorkingFiles, [string]$PythonExe) {
  $err = $false
  $missingShellcheck = $false

  $bashCmd = Get-Command bash -ErrorAction SilentlyContinue
  $gitBash = 'C:\Program Files\Git\bin\bash.exe'
  $bashExe = if (Test-Path $gitBash) { $gitBash } elseif ($bashCmd) { $bashCmd.Source } else { $null }
  $hasShellcheck = [bool](Get-Command shellcheck -ErrorAction SilentlyContinue)

  foreach ($rel in $WorkingFiles) {
    if ($rel -notmatch '^(scripts|tests)/') { continue }
    $full = Join-Path $Root ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()

    if ($ext -eq '.ps1') {
      $tokens = $null
      $parseErrors = $null
      [void][System.Management.Automation.Language.Parser]::ParseFile($full, [ref]$tokens, [ref]$parseErrors)
      if ($parseErrors -and $parseErrors.Count -gt 0) {
        Write-Fail "PowerShell syntax error in ${rel}: $($parseErrors[0].Message)"
        $err = $true
      }
    } elseif ($ext -eq '.sh') {
      if ($bashExe) {
        & $bashExe -n $full 2>$null
        if ($LASTEXITCODE -ne 0) {
          Write-Fail "Bash syntax error in $rel"
          $err = $true
        }
      }
      if ($hasShellcheck) {
        $prevErrPref = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
          $scOut = & shellcheck -s bash $full 2>&1
          $scExit = $LASTEXITCODE
        } finally {
          $ErrorActionPreference = $prevErrPref
        }
        if ($scExit -ne 0) {
          Write-Fail "shellcheck reported issues in $rel"
          foreach ($line in @($scOut)) { [Console]::Error.WriteLine("$line") }
          $err = $true
        }
      } else {
        $missingShellcheck = $true
      }
    } elseif ($ext -eq '.py') {
      if ($PythonExe) {
        & $PythonExe -c 'import pathlib, sys; compile(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"), sys.argv[1], "exec")' $full 2>$null
        if ($LASTEXITCODE -ne 0) {
          Write-Fail "Python syntax error in $rel"
          $err = $true
        }
      } elseif ($Strict) {
        Write-Fail "Python required in -Strict mode to syntax-check $rel"
        $err = $true
      }
    }
  }

  if ($missingShellcheck) {
    if ($Strict) {
      Write-Fail 'shellcheck is required in -Strict mode.'
      $err = $true
    } else {
      Write-Warn 'shellcheck not installed — skipped static shell lint.'
    }
  }

  if (-not $err) {
    Write-Pass 'Script syntax checks passed.'
  }
}

# 5, 7, 8. Batch config syntax/pinning, SPDX 3-line headers, and NFR-001 token budgets
function Test-ConfigsSpdxAndBudgets([string]$Root, [string[]]$WorkingFiles, [string]$PythonExe) {
  if (-not $PythonExe) {
    if ($Strict) {
      Write-Fail 'Python 3 is required in -Strict mode for config, SPDX, and NFR-001 checks.'
      return
    }
    Write-Warn 'Python 3 not installed — running reduced PowerShell config fallback.'
    $fallbackErr = $false
    foreach ($rel in $WorkingFiles) {
      if ([System.IO.Path]::GetExtension($rel).ToLowerInvariant() -eq '.json') {
        $full = Join-Path $Root ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
        try {
          [void](Get-Content -LiteralPath $full -Raw | ConvertFrom-Json -ErrorAction Stop)
        } catch {
          Write-Fail "JSON error in ${rel}: $($_.Exception.Message)"
          $fallbackErr = $true
        }
      }
    }
    if (-not $fallbackErr) { Write-Pass 'Reduced JSON syntax check passed.' }
    return
  }

  $pyScript = @'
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
'@

  $strictFlag = if ($Strict) { '1' } else { '0' }
  $jsonPayload = ConvertTo-Json -InputObject @($WorkingFiles) -Compress
  $prevErrPref = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $output = $jsonPayload | & $PythonExe -c $pyScript $strictFlag 2>&1
  $exitCode = $LASTEXITCODE
  $ErrorActionPreference = $prevErrPref

  foreach ($item in $output) {
    $line = "$item"
    if ($line.StartsWith('WARN:')) {
      Write-Warn $line.Substring(5)
    } elseif ($line.StartsWith('INFO:')) {
      Write-Info $line.Substring(5)
    } elseif ($line.StartsWith('ERR:')) {
      [Console]::Error.WriteLine("[FAIL] $($line.Substring(4))")
    } elseif (-not [string]::IsNullOrWhiteSpace($line)) {
      [Console]::Error.WriteLine($line)
    }
  }

  if ($exitCode -eq 0) {
    Write-Pass 'Config syntax, pinning, SPDX headers, and NFR-001 checks passed.'
  } else {
    Write-Fail 'Config syntax, pinning, SPDX header, or NFR-001 check failed.'
  }
}

# 6. Canonical GPLv3 LICENSE SHA-256 verification
function Test-License([string]$Root) {
  $expectedSha = '3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986'
  $licensePath = Join-Path $Root 'LICENSE'
  if (-not (Test-Path -LiteralPath $licensePath)) {
    Write-Fail 'LICENSE file missing.'
    return
  }

  $actualSha = (Get-FileHash -Algorithm SHA256 -LiteralPath $licensePath).Hash.ToLowerInvariant()
  if ($actualSha -ne $expectedSha) {
    Write-Fail "LICENSE SHA-256 mismatch (got $actualSha, expected $expectedSha)."
    return
  }

  Write-Pass "Canonical GPLv3 LICENSE SHA-256 verified ($expectedSha)."
}

# 9. Project-specific extension hooks (customize after fork)
function Invoke-ProjectLinters {
  # Example: ruff check . | eslint . | golangci-lint run | cargo clippy -- -D warnings
  Write-Info 'Hook Invoke-ProjectLinters: no project linter configured yet.'
}

function Invoke-ProjectTests {
  # Example: pytest | npm test | go test ./... | cargo test
  Write-Info 'Hook Invoke-ProjectTests: no project test suite configured yet.'
}

function Invoke-ProjectSecurityChecks {
  # Example: reuse lint | osv-scanner . | trivy fs . | cargo deny check licenses
  Write-Info 'Hook Invoke-ProjectSecurityChecks: no additional security scanner configured yet.'
}

$repoRoot = Resolve-RepoRoot
Push-Location $repoRoot
try {
  Write-Info "Starting Layer-1 verification in: $repoRoot (strict=$([int]$Strict.IsPresent))"
  $workingFiles = @(Get-WorkingFileList -Root $repoRoot)
  $textFiles = @($workingFiles | Where-Object { -not (Test-BinaryExtension $_) })
  $pythonExe = Find-Python

  Test-TrackedSecrets
  Test-MergeMarkers -Root $repoRoot -TextFiles $textFiles
  Test-SecretScan -Root $repoRoot -TextFiles $textFiles
  Test-Scripts -Root $repoRoot -WorkingFiles $workingFiles -PythonExe $pythonExe
  Test-ConfigsSpdxAndBudgets -Root $repoRoot -WorkingFiles $workingFiles -PythonExe $pythonExe
  Test-License -Root $repoRoot

  Invoke-ProjectLinters
  Invoke-ProjectTests
  Invoke-ProjectSecurityChecks

  if ($script:Failures -gt 0) {
    [Console]::Error.WriteLine("`n[RESULT] VERIFICATION FAILED ($script:Failures failure(s))")
    exit 1
  }

  Write-Output "`n[RESULT] VERIFICATION PASSED (0 failures)"
} finally {
  Pop-Location
}
