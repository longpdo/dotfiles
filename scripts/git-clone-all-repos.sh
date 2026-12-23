#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

usage() {
  echo "Usage:"
  echo "  $(basename "$0") [--dry-run] <directory> <manifest>"
}

valid_path() {
  local path="$1"

  case "/$path/" in
    *"//"*|*"/../"*|*"/./"*|*"/.git/"*)
      return 1
      ;;
  esac
}

valid_parents() {
  local current="$1"
  local remaining="$2"
  local segment

  while [[ "$remaining" == */* ]]; do
    segment="${remaining%%/*}"
    remaining="${remaining#*/}"
    current="$current/$segment"

    if [[ -L "$current" ||
          ( -e "$current" && ! -d "$current" ) ||
          -e "$current/.git" ]]; then
      return 1
    fi
  done
}

main() {
  require_cmd git

  local dry_run=false

  case "${1:-}" in
    --dry-run)
      dry_run=true
      shift
      ;;
    -h|--help)
      usage
      return 0
      ;;
  esac

  if [[ $# -ne 2 ]]; then
    usage
    return 1
  fi

  local root
  root="$(cd -- "$1" && pwd -P)" || fail "Invalid target directory"

  local manifest="$2"

  [[ -f "$manifest" && -r "$manifest" ]] ||
    fail "Manifest not found or unreadable"

  local cloned=0
  local skipped=0
  local planned=0
  local failed=0
  local line_number=0

  local line
  local relative_path
  local remote
  local destination
  local existing_remote

  log "Cloning repositories"
  echo "Directory: $root"
  echo "Dry run: $dry_run"

  while IFS= read -r line <&3 || [[ -n "$line" ]]; do
    line_number=$((line_number + 1))
    line="${line%$'\r'}"

    [[ -z "$line" || "$line" == \#* ]] && continue

    if [[ "$line" != *$'\t'* ]]; then
      warn "Invalid manifest entry at line $line_number"
      failed=$((failed + 1))
      continue
    fi

    relative_path="${line%%$'\t'*}"
    remote="${line#*$'\t'}"

    if [[ -z "$remote" || "$remote" == *$'\t'* ]] ||
      ! valid_path "$relative_path" ||
      ! valid_parents "$root" "$relative_path"; then

      warn "Invalid manifest entry at line $line_number"
      failed=$((failed + 1))
      continue
    fi

    destination="$root/$relative_path"

    if [[ -L "$destination" ]]; then
      warn "$relative_path is a symbolic link"
      failed=$((failed + 1))
      continue
    fi

    if [[ -e "$destination" ]]; then
      if [[ -e "$destination/.git" ]] &&
        existing_remote="$(git -C "$destination" config --local \
          --get remote.origin.url 2>/dev/null)" &&
        [[ "$existing_remote" == "$remote" ]]; then

        ok "$relative_path already cloned"
        skipped=$((skipped + 1))
      else
        warn "$relative_path already exists or has a different remote"
        failed=$((failed + 1))
      fi

      continue
    fi

    if [[ "$dry_run" == true ]]; then
      log "[dry-run] Would clone $relative_path"
      planned=$((planned + 1))
      continue
    fi

    log "Cloning $relative_path"

    if mkdir -p "$(dirname "$destination")" &&
      git clone --origin origin -- "$remote" "$destination"; then

      ok "$relative_path cloned"
      cloned=$((cloned + 1))
    else
      warn "$relative_path clone failed"
      failed=$((failed + 1))
    fi
  done 3< "$manifest"

  log "Summary"

  printf '%-24s %d\n' "Cloned:" "$cloned"
  printf '%-24s %d\n' "Already present:" "$skipped"
  printf '%-24s %d\n' "Would clone:" "$planned"
  printf '%-24s %d\n' "Failed:" "$failed"

  if (( failed > 0 )); then
    return 1
  fi

  ok "Repository setup complete"
}

main "$@"
