#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

usage() {
  cat <<EOF
Usage:
  $(basename "$0") [--fetch] [--issues-only] [directory]

Options:
  --fetch         Refresh remote-tracking branches
  --issues-only   Show only repositories requiring attention
  -h, --help      Show this help message
EOF
}

inspect_repo() {
  local repo="$1"
  local root="$2"
  local fetch="$3"
  local issues_only="$4"

  local label="${repo#"$root"/}"

  if [[ "$repo" == "$root" ]]; then
    label="."
  fi

  if [[ "$fetch" == true ]]; then
    if ! git -C "$repo" fetch \
      --all \
      --prune \
      --no-tags \
      --no-recurse-submodules \
      --quiet </dev/null; then

      warn "$label | fetch failed"
      return 2
    fi
  fi

  local status

  if ! status="$(GIT_OPTIONAL_LOCKS=0 git -C "$repo" status \
    --porcelain=v2 \
    --branch \
    --ahead-behind \
    --show-stash \
    --untracked-files=normal)"; then

    warn "$label | status failed"
    return 2
  fi

  local branch="unknown"
  local upstream=""
  local ahead="?"
  local behind="?"
  local changes=0
  local stashes=0
  local line

  while IFS= read -r line; do
    case "$line" in
      '# branch.head '*)
        branch="${line#"# branch.head "}"
        ;;
      '# branch.upstream '*)
        upstream="${line#"# branch.upstream "}"
        ;;
      '# branch.ab '*)
        read -r ahead behind <<< "${line#"# branch.ab "}"
        ahead="${ahead#+}"
        behind="${behind#-}"
        ;;
      '# stash '*)
        stashes="${line#"# stash "}"
        ;;
      '1 '*|'2 '*|'u '*|'? '*)
        changes=$((changes + 1))
        ;;
    esac
  done <<< "$status"

  local tracking="no upstream"

  if [[ -n "$upstream" ]]; then
    tracking="$upstream | ahead=$ahead behind=$behind"
  fi

  local detail="$label [$branch] | changes=$changes | $tracking | stashes=$stashes"

  if (( changes == 0 && stashes == 0 )) &&
    [[ "$branch" != "(detached)" &&
       -n "$upstream" &&
       "$ahead" == "0" &&
       "$behind" == "0" ]]; then

    if [[ "$issues_only" == false ]]; then
      ok "$detail"
    fi

    return 0
  fi

  warn "$detail"
  return 1
}

scan_repositories() {
  local root="$1"
  local fetch="$2"
  local issues_only="$3"

  local clean=0
  local attention=0
  local errors=0

  local marker
  local repo
  local status

  while IFS= read -r -d '' marker; do
    repo="${marker%/.git}"
    repo="${repo:-/}"

    if inspect_repo "$repo" "$root" "$fetch" "$issues_only"; then
      clean=$((clean + 1))
    else
      status=$?

      case "$status" in
        1) attention=$((attention + 1)) ;;
        *) errors=$((errors + 1)) ;;
      esac
    fi
  done

  log "Summary"

  printf '%-32s %d\n' "Repositories scanned:" "$((clean + attention + errors))"
  printf '%-32s %d\n' "Clean and synchronized:" "$clean"
  printf '%-32s %d\n' "Requiring attention:" "$attention"
  printf '%-32s %d\n' "Errors:" "$errors"

  if (( clean + attention + errors == 0 )); then
    warn "No Git repositories found"
    return 2
  fi

  if (( errors > 0 )); then
    return 2
  fi

  if (( attention > 0 )); then
    return 1
  fi

  ok "All repositories clean and synchronized"
}

main() {
  require_cmd git

  local root="."
  local root_set=false
  local fetch=false
  local issues_only=false

  while (( $# > 0 )); do
    case "$1" in
      --fetch)
        fetch=true
        ;;
      --issues-only)
        issues_only=true
        ;;
      -h|--help)
        usage
        return 0
        ;;
      -*)
        fail "Unknown argument: $1"
        ;;
      *)
        if [[ "$root_set" == true ]]; then
          fail "Too many directory arguments"
        fi

        root="$1"
        root_set=true
        ;;
    esac

    shift
  done

  root="$(cd -- "$root" && pwd -P)" ||
    fail "Invalid directory"

  log "Checking Git repositories"
  echo "Directory: $root"
  echo "Fetch: $fetch"

  local -a codes

  if find "$root" -mindepth 1 \
    \( -name ".git" -print0 -prune \) \
    -o \
    \( -type d \
      \( \
        -name "node_modules" \
        -o -name ".gradle" \
        -o -name ".chatgpt-exports" \
      \) -prune \
    \) |
    scan_repositories "$root" "$fetch" "$issues_only"; then

    return 0
  else
    codes=("${PIPESTATUS[@]}")

    if (( codes[0] != 0 )); then
      warn "Repository discovery failed"
      return 2
    fi

    return "${codes[1]}"
  fi
}

main "$@"
