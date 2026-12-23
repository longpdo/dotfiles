#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "gitleaks"
  elif is_linux; then
    pacman_ensure "gitleaks"
  else
    fail "Unsupported operating system"
  fi

  ok "Gitleaks bootstrap complete"
}

main "$@"
