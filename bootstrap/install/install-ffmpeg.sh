#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  if is_macos; then
    brew_ensure "ffmpeg"
  elif is_linux; then
    pacman_ensure "ffmpeg"
  else
    fail "Unsupported operating system"
  fi

  ok "FFmpeg bootstrap complete"
}

main "$@"
