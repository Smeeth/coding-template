#Requires -Version 7.0
# scripts/verify.ps1
# Run Layer-1 verification checks (secrets, syntax, license, project hooks).
# SPDX-License-Identifier: GPL-3.0-or-later

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Failures = 0

function Write-Info([string]$Message) { Write-Output "[INFO] $Message" }
function Write-Pass([string]$Message) { Write-Output "[PASS] $Message" }
function Write-Warn([string]$Message) { Write-Output "[WARN] $Message" }
function Write-Fail([string]$Message) {
  [Console]::Error.WriteLine("[FAIL] $Message")
  $script:Failures++
}

function Resolve-RepoRoot {
  if (Get-Command git -ErrorAction SilentlyContinue) {
    $gitRoot = & git rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($gitRoot)) {
      return (Resolve-Path $gitRoot).Path
    }
  }
  return (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Get-WorkingFiles([string]$Root) {
  $excludedDirs = @('.git', '.worktrees')
  $binaryExts = @('.png', '.jpg', '.jpeg', '.gif', '.webp', '.ico', '.pdf', '.zip', '.tar', '.gz', '.tgz', '.7z', '.woff', '.woff2', '.ttf', '.otf', '.exe', '.dll', '.so', '.dylib')

  Get-ChildItem -Path $Root -Recurse -File -Force | Where-Object {
    $rel = [System.IO.Path]::GetRelativePath($Root, $_.FullName)
    $segments = $rel -split '[\\/]'
    $skipDir = $false
    foreach ($d in $excludedDirs) {
      if ($segments -contains $d) { $skipDir = $true; break }
    }
    (-not $skipDir) -and ($binaryExts -notcontains $_.Extension.ToLowerInvariant())
  }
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

# 1. Forbidden tracked secret files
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
    $_ -eq '.env' -or
    ($_ -match '^\.env\.' -and $_ -ne '.env.example') -or
    $_ -match '\.(pem|key|p12|pfx|jks|keystore)$' -or
    $_ -match '(^|/)(id_rsa|id_ed25519)$'
  })

  if ($forbidden.Count -gt 0) {
    Write-Fail "Forbidden secret or .env files tracked in Git: $($forbidden -join ', ')"
  } else {
    Write-Pass 'No forbidden .env or private-key files tracked in Git.'
  }
}

# 2. Merge-conflict markers across working tree on disk
function Test-MergeMarkers([string]$Root, [System.IO.FileInfo[]]$Files) {
  $pattern = '^(<<<<<<< |=======$|>>>>>>> )'
  $hits = [System.Collections.Generic.List[string]]::new()

  foreach ($f in $Files) {
    if ($f.Name -in @('verify.sh', 'verify.ps1')) { continue }
    $rel = [System.IO.Path]::GetRelativePath($Root, $f.FullName) -replace '\\', '/'
    $lineNo = 0
    foreach ($line in [System.IO.File]::ReadLines($f.FullName)) {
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

# 3. Secret scanning (Gitleaks if available + private-key header fallback)
function Test-SecretScan([string]$Root, [System.IO.FileInfo[]]$Files) {
  if (Get-Command gitleaks -ErrorAction SilentlyContinue) {
    & gitleaks detect --source . --config .gitleaks.toml --no-git --redact 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
      Write-Pass 'Gitleaks secret scan passed.'
    } else {
      Write-Fail 'Gitleaks detected potential secrets. Inspect with: gitleaks detect --source . --config .gitleaks.toml --no-git --redact'
    }
    return
  }

  Write-Warn 'gitleaks not installed — running private-key header fallback scan.'
  $keyPattern = '-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----'
  $hits = [System.Collections.Generic.List[string]]::new()

  foreach ($f in $Files) {
    if ($f.Name -in @('verify.sh', 'verify.ps1', '.gitleaks.toml')) { continue }
    $rel = [System.IO.Path]::GetRelativePath($Root, $f.FullName) -replace '\\', '/'
    $lineNo = 0
    foreach ($line in [System.IO.File]::ReadLines($f.FullName)) {
      $lineNo++
      if ($line -match $keyPattern) {
        $hits.Add("${rel}:${lineNo}")
      }
    }
  }

  if ($hits.Count -gt 0) {
    Write-Fail "Potential private-key header detected: $($hits -join ', ')"
  } else {
    Write-Pass 'Fallback private-key header check passed.'
  }
}

# 4. Script syntax checks (PowerShell AST + optional bash -n)
function Test-Scripts([string]$Root) {
  $err = $false
  $scriptsDir = Join-Path $Root 'scripts'
  if (-not (Test-Path $scriptsDir)) { return }

  foreach ($psFile in Get-ChildItem -Path $scriptsDir -Filter '*.ps1' -File) {
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($psFile.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
      Write-Fail "PowerShell syntax error in scripts/$($psFile.Name): $($parseErrors[0].Message)"
      $err = $true
    }
  }

  $bashCmd = Get-Command bash -ErrorAction SilentlyContinue
  $gitBash = 'C:\Program Files\Git\bin\bash.exe'
  $bashExe = if (Test-Path $gitBash) { $gitBash } elseif ($bashCmd) { $bashCmd.Source } else { $null }

  if ($bashExe) {
    foreach ($shFile in Get-ChildItem -Path $scriptsDir -Filter '*.sh' -File) {
      & $bashExe -n $shFile.FullName 2>$null
      if ($LASTEXITCODE -ne 0) {
        Write-Fail "Bash syntax error in scripts/$($shFile.Name)"
        $err = $true
      }
    }
  }

  if (-not $err) {
    Write-Pass 'Script syntax checks passed.'
  }
}

# 5. Config syntax & deterministic pinning check (JSON / TOML / YAML)
function Test-ConfigSyntax([string]$Root, [System.IO.FileInfo[]]$Files) {
  $err = $false
  $py = Find-Python

  foreach ($f in $Files) {
    $rel = [System.IO.Path]::GetRelativePath($Root, $f.FullName) -replace '\\', '/'
    $ext = $f.Extension.ToLowerInvariant()

    if ($ext -eq '.json') {
      try {
        [void](Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json -ErrorAction Stop)
      } catch {
        Write-Fail "JSON error in ${rel}: $($_.Exception.Message)"
        $err = $true
      }
    } elseif ($ext -eq '.toml' -and $py) {
      & $py -c "import pathlib, tomllib; tomllib.loads(pathlib.Path(r'$($f.FullName)').read_text(encoding='utf-8'))" 2>$null
      if ($LASTEXITCODE -ne 0) {
        Write-Fail "TOML error in $rel"
        $err = $true
      }
    } elseif ($ext -in @('.yaml', '.yml')) {
      $raw = Get-Content -LiteralPath $f.FullName -Raw
      if ($raw.Contains("`t")) {
        Write-Fail "Tab indentation in YAML: $rel"
        $err = $true
      }
      if ($py) {
        & $py -c "import pathlib, sys
try:
    import yaml
except ModuleNotFoundError:
    sys.exit(0)
yaml.safe_load(pathlib.Path(r'$($f.FullName)').read_text(encoding='utf-8'))" 2>$null
        if ($LASTEXITCODE -ne 0) {
          Write-Fail "YAML error in $rel"
          $err = $true
        }
      }
    }

    if ($ext -in @('.yaml', '.yml', '.json', '.toml') -or $f.Name -match '^(Dockerfile|Containerfile)') {
      $lineNo = 0
      foreach ($line in [System.IO.File]::ReadLines($f.FullName)) {
        $lineNo++
        $trimmed = $line.Trim()
        if ($trimmed -and -not $trimmed.StartsWith('#') -and ($trimmed -match ':latest|-latest')) {
          Write-Fail "Unpinned latest tag in ${rel}:${lineNo}: $trimmed"
          $err = $true
        }
      }
    }
  }

  if (-not $err) {
    Write-Pass 'Config syntax and version-pin checks passed.'
  }
}

# 6. Canonical GPLv3 LICENSE verification
function Test-License([string]$Root) {
  $licensePath = Join-Path $Root 'LICENSE'
  if (-not (Test-Path $licensePath)) {
    Write-Fail 'LICENSE file missing.'
    return
  }

  $bytes = [System.IO.File]::ReadAllBytes($licensePath)
  $text = [System.Text.Encoding]::UTF8.GetString($bytes)
  $lines = @($text -split "`r?`n")
  if ($lines.Count -gt 0 -and $lines[-1] -eq '') {
    $lines = $lines[0..($lines.Count - 2)]
  }

  if ($lines.Count -ne 674 -or $bytes.Length -lt 35000) {
    Write-Fail "LICENSE integrity check failed (lines=$($lines.Count) expected 674, bytes=$($bytes.Length) expected >=35000)."
    return
  }

  if (-not ($text.Contains('GNU GENERAL PUBLIC LICENSE') -and $text.Contains('END OF TERMS AND CONDITIONS'))) {
    Write-Fail 'LICENSE missing required canonical GPLv3 markers.'
    return
  }

  Write-Pass "Canonical GPLv3 LICENSE verified ($($lines.Count) lines, $($bytes.Length) bytes)."
}

# 7. Project-specific extension hooks (customize after fork)
function Invoke-ProjectLinters {
  # Example: ruff check . | eslint . | golangci-lint run | cargo clippy -- -D warnings
  Write-Info 'Hook Invoke-ProjectLinters: no project linter configured yet.'
}

function Invoke-ProjectTests {
  # Example: pytest | npm test | go test ./... | cargo test
  Write-Info 'Hook Invoke-ProjectTests: no project test suite configured yet.'
}

function Invoke-ProjectSecurityChecks {
  # Example: osv-scanner . | trivy fs . | cargo audit | semgrep --error
  Write-Info 'Hook Invoke-ProjectSecurityChecks: no additional security scanner configured yet.'
}

$repoRoot = Resolve-RepoRoot
Push-Location $repoRoot
try {
  Write-Info "Starting Layer-1 verification in: $repoRoot"
  $workingFiles = @(Get-WorkingFiles -Root $repoRoot)

  Test-TrackedSecrets
  Test-MergeMarkers -Root $repoRoot -Files $workingFiles
  Test-SecretScan -Root $repoRoot -Files $workingFiles
  Test-Scripts -Root $repoRoot
  Test-ConfigSyntax -Root $repoRoot -Files $workingFiles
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
