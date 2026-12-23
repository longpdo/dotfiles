#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "zed" --cask --app-path "/Applications/Zed.app"
  elif is_linux; then
    pacman_ensure "zed"
  else
    fail "Unsupported operating system"
  fi

  ok "Zed bootstrap complete"
}

main "$@"
