# shellcheck shell=bash

run() {
  local script="$1"
  shift

  [[ -f "$script" ]] || fail "Script not found: $script"
  [[ -x "$script" ]] || fail "Script not executable: $script"

  log "Running $(basename "$script")"

  "$script" "$@"
}
