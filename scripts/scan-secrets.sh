#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_cmd gitleaks

  if (( $# > 1 )); then
    echo "Usage: $(basename "$0") [directory]"
    return 1
  fi

  local target
  target="$(cd -- "${1:-.}" && pwd -P)"

  local -a modes=(dir)

  if [[ -e "$target/.git" ]]; then
    modes+=(git)
  fi

  local mode
  local -a args
  local status
  local found=0
  local errors=0

  log "Scanning $target for secrets"

  for mode in "${modes[@]}"; do
    args=(
      --redact=100
      --verbose
      --no-banner
      --exit-code 10
    )

    if [[ "$mode" == "git" ]]; then
      args+=(--log-opts="--all")
      log "Scanning Git history"
    else
      log "Scanning current files"
    fi

    if gitleaks "$mode" "${args[@]}" "$target"; then
      ok "No secrets detected ($mode)"
    else
      status=$?

      if (( status == 10 )); then
        warn "Potential secrets detected ($mode)"
        found=1
      else
        warn "Scan failed ($mode, exit code $status)"
        errors=1
      fi
    fi
  done

  if (( errors > 0 )); then
    warn "Secret scanning completed with errors"
    return 2
  fi

  if (( found > 0 )); then
    warn "Potential secrets detected"
    return 1
  fi

  ok "Secret scanning complete"
}

main "$@"
