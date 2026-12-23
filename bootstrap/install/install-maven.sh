#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "maven"
  elif is_linux; then
    pacman_ensure "maven"
  else
    fail "Unsupported operating system"
  fi

  ok "maven bootstrap complete"
}

main "$@"
