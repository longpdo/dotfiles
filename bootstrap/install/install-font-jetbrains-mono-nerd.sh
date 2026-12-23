#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "font-jetbrains-mono-nerd-font" --cask
  elif is_linux; then
    pacman_ensure "ttf-jetbrains-mono-nerd"
  else
    fail "Unsupported operating system"
  fi

  ok "JetBrains Mono Nerd Font bootstrap complete"
}

main "$@"
