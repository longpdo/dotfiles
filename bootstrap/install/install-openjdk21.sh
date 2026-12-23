#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "openjdk@21"
  elif is_linux; then
    pacman_ensure "jdk21-openjdk"
  else
    fail "Unsupported operating system"
  fi

  ok "OpenJDK 21 bootstrap complete"
}

main "$@"
