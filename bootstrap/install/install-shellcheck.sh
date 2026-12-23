#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "shellcheck"
  elif is_linux; then
    pacman_ensure "shellcheck"
  else
    fail "Unsupported operating system"
  fi

  ok "shellcheck bootstrap complete"
}

main "$@"
