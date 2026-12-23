#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "fzf"
  elif is_linux; then
    pacman_ensure "fzf"
  else
    fail "Unsupported operating system"
  fi

  ok "fzf bootstrap complete"
}

main "$@"
