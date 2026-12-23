# shellcheck shell=bash

ADMIN_AVAILABLE=0
SUDO_KEEPALIVE_PID=""

sudo_cleanup() {
  if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    wait "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    SUDO_KEEPALIVE_PID=""
  fi

  ADMIN_AVAILABLE=0
}

sudo_init() {
  local mode="${1:-optional}"
  local prompt="${2:-Apply administrator settings? [y/N] }"
  local response

  case "$mode" in
    optional|required) ;;
    *) fail "Unknown sudo mode: $mode" ;;
  esac

  if (( ADMIN_AVAILABLE )); then
    return 0
  fi

  if ! have sudo; then
    if [[ "$mode" == "required" ]]; then
      fail "sudo is not installed"
    fi

    warn "sudo is not installed; continuing without administrator privileges"
    return 0
  fi

  if [[ "$mode" == "optional" ]]; then
    if [[ ! -t 0 ]]; then
      warn "Non-interactive session; skipping administrator privileges"
      return 0
    fi

    read -r -p "$prompt" response || return 0

    case "$response" in
      [yY]|[yY][eE][sS]) ;;
      *) return 0 ;;
    esac
  fi

  log "Requesting sudo privileges"

  if sudo -v; then
    ADMIN_AVAILABLE=1

    trap sudo_cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    (
      while sudo -n -v; do
        sleep 60
      done
    ) >/dev/null 2>&1 &

    SUDO_KEEPALIVE_PID=$!

    ok "Administrator privileges available"
  elif [[ "$mode" == "required" ]]; then
    fail "Administrator privileges required"
  else
    warn "Administrator privileges unavailable; continuing without sudo"
  fi
}

sudo_available() {
  (( ADMIN_AVAILABLE ))
}
