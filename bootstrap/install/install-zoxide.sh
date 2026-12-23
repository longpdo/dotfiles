#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "zoxide"
  elif is_linux; then
    pacman_ensure "zoxide"
  else
    fail "Unsupported operating system"
  fi

  ok "zoxide bootstrap complete"
}

main "$@"
