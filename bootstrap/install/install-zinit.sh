#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

install_zinit_linux() {
  require_cmd git
  require_cmd zsh

  local zinit_dir="$HOME/.local/share/zinit/zinit.git"

  log "Ensuring zinit is installed (Git)"

  if [[ -f "$zinit_dir/zinit.zsh" ]]; then
    ok "zinit already installed"
    return 0
  fi

  mkdir -p "$(dirname "$zinit_dir")"

  git clone https://github.com/zdharma-continuum/zinit.git "$zinit_dir"

  changed "zinit installed"
}

main() {
  require_non_root

  if is_macos; then
    brew_ensure "zinit"
  elif is_linux; then
    install_zinit_linux
  else
    fail "Unsupported operating system"
  fi

  ok "zinit bootstrap complete"
}

main "$@"
