#Requires -Version 7.0
# scripts/worktree.ps1
# Create, list, inspect, and remove isolated Git worktrees under .worktrees/.
# SPDX-License-Identifier: GPL-3.0-or-later

[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [ValidateSet('create', 'add', 'list', 'ls', 'status', 'remove', 'rm', 'clean', 'help')]
  [string]$Command = 'help',

  [Parameter(Position = 1)]
  [string]$TaskName,

  [Parameter(Position = 2)]
  [string]$BranchName,

  [Parameter(Position = 3)]
  [string]$BaseRef = 'HEAD',

  [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Show-Usage {
  @'
Usage:
  pwsh -File ./scripts/worktree.ps1 create <task-name> [branch-name] [base-ref]
  pwsh -File ./scripts/worktree.ps1 list
  pwsh -File ./scripts/worktree.ps1 status <task-name>
  pwsh -File ./scripts/worktree.ps1 remove <task-name> [-Force]
  pwsh -File ./scripts/worktree.ps1 help

Rules:
  - <task-name> must match ^[a-z0-9][a-z0-9._-]{0,63}$ (no '..', '/', or '\').
  - Worktrees live under .worktrees/<task-name>.
  - Defaults: branch=task/<task-name>, base-ref=HEAD.
'@
}

function Stop-WithError([string]$Message) {
  [Console]::Error.WriteLine("[ERROR] $Message")
  exit 1
}

function Get-RepoPath {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Stop-WithError 'git is not installed or not in PATH.'
  }
  $root = & git rev-parse --show-toplevel 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($root)) {
    Stop-WithError 'Not inside a Git repository.'
  }
  $resolved = (Resolve-Path $root).Path
  return @{
    Root = $resolved
    Base = Join-Path $resolved '.worktrees'
  }
}

function Test-TaskName([string]$Name) {
  if ([string]::IsNullOrWhiteSpace($Name)) {
    Stop-WithError 'Task name must not be empty.'
  }
  if ($Name.Contains('..') -or $Name.Contains('/') -or $Name.Contains('\')) {
    Stop-WithError "Invalid task name '$Name': path separators and '..' are forbidden."
  }
  if ($Name -cnotmatch '\A[a-z0-9][a-z0-9._-]{0,63}\z') {
    Stop-WithError "Invalid task name '$Name'. Allowed: [a-z0-9][a-z0-9._-]{0,63}."
  }
}

if ($Command -eq 'help') {
  Show-Usage
  exit 0
}

$paths = Get-RepoPath

switch ($Command) {
  { $_ -in 'create', 'add' } {
    Test-TaskName $TaskName
    $branch = if ([string]::IsNullOrWhiteSpace($BranchName)) { "task/$TaskName" } else { $BranchName }
    $targetDir = Join-Path $paths.Base $TaskName

    & git rev-parse --verify $BaseRef 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { Stop-WithError "Base ref '$BaseRef' does not exist." }
    if (Test-Path $targetDir) { Stop-WithError "Target path already exists: $targetDir" }

    if (-not (Test-Path $paths.Base)) {
      New-Item -ItemType Directory -Path $paths.Base | Out-Null
    }

    & git show-ref --verify --quiet "refs/heads/$branch"
    if ($LASTEXITCODE -eq 0) {
      & git worktree add $targetDir $branch
    } else {
      & git worktree add -b $branch $targetDir $BaseRef
    }
    if ($LASTEXITCODE -ne 0) { Stop-WithError 'git worktree add failed.' }

    Write-Output "[OK] Worktree created:`n     Path:   $targetDir`n     Branch: $branch"
  }

  { $_ -in 'list', 'ls' } {
    & git worktree list
    if ($LASTEXITCODE -ne 0) { Stop-WithError 'git worktree list failed.' }
  }

  'status' {
    Test-TaskName $TaskName
    $targetDir = Join-Path $paths.Base $TaskName
    if (-not (Test-Path $targetDir -PathType Container)) { Stop-WithError "Worktree not found: $targetDir" }
    & git -C $targetDir status --short --branch
    if ($LASTEXITCODE -ne 0) { Stop-WithError 'git status failed.' }
  }

  { $_ -in 'remove', 'rm', 'clean' } {
    Test-TaskName $TaskName
    $targetDir = Join-Path $paths.Base $TaskName
    if (-not (Test-Path $targetDir -PathType Container)) { Stop-WithError "Worktree not found: $targetDir" }

    $dirty = & git -C $targetDir status --porcelain
    if (-not [string]::IsNullOrWhiteSpace(($dirty -join '')) -and -not $Force) {
      Stop-WithError "Worktree '$targetDir' has uncommitted changes. Commit first or pass -Force after approval."
    }

    if ($Force) {
      & git worktree remove --force $targetDir
    } else {
      & git worktree remove $targetDir
    }
    if ($LASTEXITCODE -ne 0) { Stop-WithError 'git worktree remove failed.' }

    & git worktree prune
    Write-Output "[OK] Worktree removed and pruned: $targetDir"
  }
}
