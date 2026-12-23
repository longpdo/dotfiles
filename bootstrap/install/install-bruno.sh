#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "bruno" --cask --app-path "/Applications/Bruno.app"
  elif is_linux; then
    if pacman -Si bruno-bin >/dev/null 2>&1; then
      pacman_ensure "bruno-bin"
    else
      aur_ensure "bruno-bin"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "Bruno bootstrap complete"
}

main "$@"
