#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "google-chrome" --cask --app-path "/Applications/Google Chrome.app"
  elif is_linux; then
    if pacman -Si google-chrome >/dev/null 2>&1; then
      pacman_ensure "google-chrome"
    else
      aur_ensure "google-chrome"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "Google Chrome bootstrap complete"
}

main "$@"
