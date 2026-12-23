# shellcheck shell=bash

brew_find() {
  if have brew; then
    command -v brew
  elif [[ -x /opt/homebrew/bin/brew ]]; then
    printf '%s\n' "/opt/homebrew/bin/brew"
  elif [[ -x /usr/local/bin/brew ]]; then
    printf '%s\n' "/usr/local/bin/brew"
  else
    return 1
  fi
}

brew_init() {
  local brew_bin
  brew_bin="$(brew_find)" || fail "Homebrew is not installed"

  eval "$("$brew_bin" shellenv)"
}

brew_ensure() {
  local name="$1"; shift || true

  local kind="formula"
  local app_path=""

  brew_init

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --cask)     kind="cask"; shift ;;
      --formula)  kind="formula"; shift ;;
      --app-path)
        [[ $# -ge 2 ]] || fail "Missing value for --app-path"
        app_path="$2"
        shift 2
        ;;
      *)
        fail "brew_ensure: unknown argument: $1"
        ;;
    esac
  done

  if [[ "$kind" == "cask" ]]; then
    log "Ensuring $name is installed (Homebrew cask)"

    if brew list --cask "$name" >/dev/null 2>&1; then
      ok "$name already installed"
    else
      brew install --cask "$name"
      changed "$name installed"
    fi

    if [[ -n "$app_path" ]]; then
      remove_quarantine_if_present "$app_path"
    fi
  else
    log "Ensuring $name is installed (Homebrew formula)"

    if brew list --formula "$name" >/dev/null 2>&1; then
      ok "$name already installed"
    else
      brew install --formula "$name"
      changed "$name installed"
    fi
  fi
}
