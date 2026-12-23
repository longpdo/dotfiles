#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_linux
  require_non_root

  aur_init

  log "Updating AUR packages"
  paru -Sua

  ok "AUR update complete"
}

main "$@"
