#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "navi"
  elif is_linux; then
    if pacman -Si navi >/dev/null 2>&1; then
      pacman_ensure "navi"
    else
      aur_ensure "navi"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "navi bootstrap complete"
}

main "$@"
