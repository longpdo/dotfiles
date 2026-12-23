#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "bitwarden" --cask --app-path "/Applications/Bitwarden.app"
  elif is_linux; then
    pacman_ensure "bitwarden"
  else
    fail "Unsupported operating system"
  fi

  ok "Bitwarden bootstrap complete"
}

main "$@"
