#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "intellij-idea" --cask --app-path "/Applications/IntelliJ IDEA.app"
  elif is_linux; then
    if pacman -Si intellij-idea-ultimate-edition >/dev/null 2>&1; then
      pacman_ensure "intellij-idea-ultimate-edition"
    else
      aur_ensure "intellij-idea-ultimate-edition"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "IntelliJ IDEA bootstrap complete"
}

main "$@"
