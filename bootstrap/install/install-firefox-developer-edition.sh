#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "firefox@developer-edition" --cask \
      --app-path "/Applications/Firefox Developer Edition.app"
  elif is_linux; then
    pacman_ensure "firefox-developer-edition"
  else
    fail "Unsupported operating system"
  fi

  ok "Firefox Developer Edition bootstrap complete"
}

main "$@"
