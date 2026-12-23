# shellcheck shell=bash

aur_init() {
  require_linux
  require_non_root
  require_cmd paru
}

aur_ensure() {
  local name="$1"

  aur_init

  log "Ensuring $name is installed (AUR)"

  if pacman -Q "$name" >/dev/null 2>&1; then
    ok "$name already installed"
  else
    paru -S --needed "$name"
    changed "$name installed"
  fi
}
