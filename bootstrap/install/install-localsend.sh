#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "localsend" --cask --app-path "/Applications/LocalSend.app"
  elif is_linux; then
    if pacman -Si localsend-bin >/dev/null 2>&1; then
      pacman_ensure "localsend-bin"
    else
      aur_ensure "localsend-bin"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "LocalSend bootstrap complete"
}

main "$@"
