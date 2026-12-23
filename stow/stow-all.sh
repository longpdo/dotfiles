#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

STOW_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

main() {
  if is_macos; then
    brew_init
  fi

  require_cmd stow

  local -a packages=(
    zsh
    git
    starship
    ghostty
  )

  local -a flags=(
    --dir "$STOW_DIR"
    --target "$HOME"
    --verbose
  )

  case "${1:-}" in
    --dry-run|-n)
      flags+=(--simulate)
      log "Dry run: no changes will be made"
      ;;
    "")
      ;;
    *)
      fail "Unknown argument: $1"
      ;;
  esac

  log "Stowing dotfiles"

  stow "${flags[@]}" "${packages[@]}"

  if [[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]]; then
    ok "Stow dry run complete"
  else
    ok "Dotfiles bootstrap complete"
  fi
}

main "$@"
