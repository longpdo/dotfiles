#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "scc"
  elif is_linux; then
    if pacman -Si scc >/dev/null 2>&1; then
      pacman_ensure "scc"
    else
      aur_ensure "scc"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "scc bootstrap complete"
}

main "$@"
