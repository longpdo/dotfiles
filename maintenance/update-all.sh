#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

MAINT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

main() {
  require_non_root

  log "Starting maintenance run"

  local failed=0

  if is_macos; then
    if ! run "$MAINT_DIR/update-macos.sh"; then
      warn "macOS maintenance failed"
      failed=$((failed + 1))
    fi

    if ! run "$MAINT_DIR/update-brew.sh"; then
      warn "Homebrew maintenance failed"
      failed=$((failed + 1))
    fi
  elif is_linux; then
    if ! run "$MAINT_DIR/update-pacman.sh"; then
      warn "Pacman maintenance failed"
      warn "Skipping AUR maintenance"
      failed=$((failed + 1))
    elif ! run "$MAINT_DIR/update-aur.sh"; then
      warn "AUR maintenance failed"
      failed=$((failed + 1))
    fi
  else
    fail "Unsupported operating system"
  fi

  if ! run "$MAINT_DIR/update-zinit.sh"; then
    warn "Zinit maintenance failed"
    failed=$((failed + 1))
  fi

  if (( failed > 0 )); then
    warn "Maintenance completed with $failed failed tasks"
    return 1
  fi

  ok "All maintenance completed"
}

main "$@"
