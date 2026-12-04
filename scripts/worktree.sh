#!/usr/bin/env bash
# scripts/worktree.sh
# Create, list, inspect, and remove isolated Git worktrees under .worktrees/.
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./scripts/worktree.sh create <task-name> [branch-name] [base-ref]
  ./scripts/worktree.sh list
  ./scripts/worktree.sh status <task-name>
  ./scripts/worktree.sh remove <task-name> [--force]
  ./scripts/worktree.sh help

Rules:
  - <task-name> must match ^[a-z0-9][a-z0-9._-]{0,63}$ (no '..', '/', or '\').
  - Worktrees live under .worktrees/<task-name>.
  - Defaults: branch=task/<task-name>, base-ref=HEAD.
EOF
}

die() {
  printf '[ERROR] %s\n' "$1" >&2
  exit 1
}

require_git_repo() {
  command -v git >/dev/null 2>&1 || die "git is not installed or not in PATH."
  REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "Not inside a Git repository."
  WORKTREE_BASE="$REPO_ROOT/.worktrees"
}

validate_task_name() {
  local name="$1"
  [[ -n "$name" ]] || die "Task name must not be empty."

  case "$name" in
    *..*|*/*|*\\*)
      die "Invalid task name '$name': path separators and '..' are forbidden."
      ;;
  esac

  if [[ ! "$name" =~ ^[a-z0-9][a-z0-9._-]{0,63}$ ]]; then
    die "Invalid task name '$name'. Allowed: [a-z0-9][a-z0-9._-]{0,63}."
  fi
}

cmd_create() {
  [[ "$#" -ge 1 ]] || die "Missing <task-name>. Run './scripts/worktree.sh help'."
  validate_task_name "$1"

  local task_name="$1"
  local branch_name="${2:-task/$task_name}"
  local base_ref="${3:-HEAD}"
  local target_dir="$WORKTREE_BASE/$task_name"

  git rev-parse --verify "$base_ref" >/dev/null 2>&1 || die "Base ref '$base_ref' does not exist."
  [[ ! -e "$target_dir" ]] || die "Target path already exists: $target_dir"

  mkdir -p "$WORKTREE_BASE"

  if git show-ref --verify --quiet "refs/heads/$branch_name"; then
    git worktree add "$target_dir" "$branch_name"
  else
    git worktree add -b "$branch_name" "$target_dir" "$base_ref"
  fi

  printf '[OK] Worktree created:\n     Path:   %s\n     Branch: %s\n' "$target_dir" "$branch_name"
}

cmd_list() {
  git worktree list
}

cmd_status() {
  [[ "$#" -ge 1 ]] || die "Missing <task-name>."
  validate_task_name "$1"
  local target_dir="$WORKTREE_BASE/$1"
  [[ -d "$target_dir" ]] || die "Worktree not found: $target_dir"
  git -C "$target_dir" status --short --branch
}

cmd_remove() {
  [[ "$#" -ge 1 ]] || die "Missing <task-name>."
  validate_task_name "$1"

  local task_name="$1"
  local force_flag="${2:-}"
  local target_dir="$WORKTREE_BASE/$task_name"

  [[ -d "$target_dir" ]] || die "Worktree not found: $target_dir"

  local dirty
  dirty="$(git -C "$target_dir" status --porcelain)"
  if [[ -n "$dirty" && "$force_flag" != "--force" ]]; then
    die "Worktree '$target_dir' has uncommitted changes. Commit first or pass --force after approval."
  fi

  if [[ "$force_flag" == "--force" ]]; then
    git worktree remove --force "$target_dir"
  else
    git worktree remove "$target_dir"
  fi

  git worktree prune
  printf '[OK] Worktree removed and pruned: %s\n' "$target_dir"
}

main() {
  [[ "$#" -ge 1 ]] || { usage; exit 1; }
  local action="$1"
  shift

  case "$action" in
    help|-h|--help)
      usage
      exit 0
      ;;
  esac

  require_git_repo

  case "$action" in
    create|add)     cmd_create "$@" ;;
    list|ls)        cmd_list ;;
    status)         cmd_status "$@" ;;
    remove|rm|clean) cmd_remove "$@" ;;
    *)
      usage >&2
      die "Unknown command: '$action'"
      ;;
  esac
}

main "$@"
