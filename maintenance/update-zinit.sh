#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_non_root
  require_cmd zsh

  log "Updating Zinit plugins"

  zsh -f -c '
    if [[ -r "${HOMEBREW_PREFIX:-/nonexistent}/opt/zinit/zinit.zsh" ]]; then
      source "$HOMEBREW_PREFIX/opt/zinit/zinit.zsh"
    elif [[ -r /opt/homebrew/opt/zinit/zinit.zsh ]]; then
      source /opt/homebrew/opt/zinit/zinit.zsh
    elif [[ -r /usr/local/opt/zinit/zinit.zsh ]]; then
      source /usr/local/opt/zinit/zinit.zsh
    elif [[ -r /usr/share/zinit/zinit.zsh ]]; then
      source /usr/share/zinit/zinit.zsh
    elif [[ -r "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]]; then
      source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
    else
      echo "Zinit not installed; skipping plugin updates"
      exit 0
    fi

    zinit update --all
  '

  ok "Zinit maintenance complete"
}

main "$@"
