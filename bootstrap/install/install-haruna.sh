#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  require_linux
  pacman_ensure "haruna"
  ok "Haruna bootstrap complete"
}

main "$@"
