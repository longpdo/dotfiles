#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_macos
  require_non_root
  brew_init

  local failed=0

  log "Updating Homebrew metadata"
  brew update
  ok "Homebrew metadata updated"

  log "Upgrading installed formulae"
  if brew upgrade --formula; then
    ok "Formula upgrades complete"
  else
    warn "Some formula upgrades failed"
    failed=1
  fi

  log "Upgrading installed casks"
  if brew upgrade --cask --greedy; then
    ok "Cask upgrades complete"
  else
    warn "Some cask upgrades failed"
    failed=1
  fi

  log "Removing unused dependencies"
  if ! brew autoremove; then
    warn "Could not remove unused dependencies"
    failed=1
  fi

  log "Cleaning up old versions and caches"
  if ! brew cleanup; then
    warn "Homebrew cleanup failed"
    failed=1
  fi

  log "Running brew doctor (non-fatal)"
  if brew doctor; then
    ok "brew doctor looks good"
  else
    warn "brew doctor reported issues"
  fi

  log "Checking remaining outdated formulae"
  if ! brew outdated --formula; then
    failed=1
  fi

  log "Checking remaining outdated casks"
  if ! brew outdated --cask --greedy; then
    failed=1
  fi

  if (( failed )); then
    warn "Homebrew maintenance completed with errors"
    return 1
  fi

  ok "Homebrew maintenance complete"
}

main "$@"
