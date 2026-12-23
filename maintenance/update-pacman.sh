#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_linux
  require_non_root

  sudo_init required
  pacman_init

  log "Updating system packages"
  sudo -n pacman -Syu

  ok "Pacman update complete"
}

main "$@"
