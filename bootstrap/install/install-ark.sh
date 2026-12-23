#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  require_linux

  pacman_ensure "ark"
  pacman_ensure "7zip"
  pacman_ensure "unrar"
  pacman_ensure "zip"
  pacman_ensure "unzip"

  ok "Ark bootstrap complete"
}

main "$@"
