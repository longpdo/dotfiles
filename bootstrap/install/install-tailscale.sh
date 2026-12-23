#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "tailscale" --cask --app-path "/Applications/Tailscale.app"
  elif is_linux; then
    pacman_ensure "tailscale"

    log "Ensuring tailscaled service is enabled and running"
    sudo systemctl enable --now tailscaled.service
  else
    fail "Unsupported operating system"
  fi

  ok "Tailscale bootstrap complete"
}

main "$@"
