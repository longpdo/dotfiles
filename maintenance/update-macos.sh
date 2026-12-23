#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_macos
  require_non_root

  log "Checking macOS software updates"

  local out
  if ! out="$(LC_ALL=C softwareupdate -l 2>&1)"; then
    warn "Could not check macOS software updates"
    printf '%s\n' "$out"
    return 1
  fi

  printf '%s\n' "$out"

  if [[ "$out" == *"No new software available"* ]]; then
    ok "macOS is up to date"
    return 0
  fi

  sudo_init optional "Install available macOS updates? [y/N] "

  if ! sudo_available; then
    warn "Skipping macOS updates"
    return 0
  fi

  log "Installing macOS updates (may require restart)"
  sudo -n softwareupdate -ia --verbose

  ok "macOS maintenance complete"
}

main "$@"
