#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  require_macos
  brew_ensure "macpacker" --cask --app-path "/Applications/MacPacker.app"
  ok "MacPacker bootstrap complete"
}

main "$@"