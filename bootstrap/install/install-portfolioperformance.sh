#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "portfolioperformance" --cask \
      --app-path "/Applications/PortfolioPerformance.app"
  elif is_linux; then
    if pacman -Si portfolio-performance >/dev/null 2>&1; then
      pacman_ensure "portfolio-performance"
    else
      aur_ensure "portfolio-performance"
    fi
  else
    fail "Unsupported operating system"
  fi

  ok "Portfolio Performance bootstrap complete"
}

main "$@"
