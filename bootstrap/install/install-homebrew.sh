#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

ensure_xcode_clt() {
  log "Ensuring Xcode Command Line Tools are installed"

  if xcode-select -p >/dev/null 2>&1; then
    ok "Xcode Command Line Tools already installed"
    return 0
  fi

  warn "Xcode Command Line Tools not found. Triggering install dialog..."
  xcode-select --install >/dev/null 2>&1 || true

  cat <<'EOF'
Please complete the Xcode Command Line Tools installation dialog,
then re-run this script.
EOF

  exit 1
}

ensure_brew() {
  log "Ensuring Homebrew is installed"

  if brew_find >/dev/null; then
    brew_init
    ok "Homebrew already installed"
    return 0
  fi

  log "Installing Homebrew..."

  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  brew_init

  changed "Homebrew installed"
}

main() {
  require_macos
  ensure_xcode_clt
  ensure_brew

  ok "Homebrew bootstrap complete"
}

main "$@"
