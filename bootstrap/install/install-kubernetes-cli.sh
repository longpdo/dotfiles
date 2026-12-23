#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "kubernetes-cli"
  elif is_linux; then
    pacman_ensure "kubectl"
  else
    fail "Unsupported operating system"
  fi

  ok "Kubernetes CLI bootstrap complete"
}

main "$@"
