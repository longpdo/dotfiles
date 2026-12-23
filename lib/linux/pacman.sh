# shellcheck shell=bash

pacman_init() {
  require_linux
  require_cmd pacman
  require_cmd sudo
}

pacman_ensure() {
  local name="$1"

  pacman_init

  log "Ensuring $name is installed (Pacman)"

  if pacman -Q "$name" >/dev/null 2>&1; then
    ok "$name already installed"
  else
    sudo pacman -S --needed --noconfirm "$name"
    changed "$name installed"
  fi
}
