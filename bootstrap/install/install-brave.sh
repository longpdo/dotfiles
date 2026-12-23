#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "brave-browser" --cask --app-path "/Applications/Brave Browser.app"
  elif is_linux; then
    if pacman -Si brave-bin >/dev/null 2>&1; then
      pacman_ensure "brave-bin"
    else
      aur_ensure "brave-bin"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "Brave bootstrap complete"
}

main "$@"
