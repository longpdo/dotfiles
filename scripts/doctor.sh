#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ISSUES=0

check() {
  local label="$1"
  shift

  if "$@"; then
    ok "$label"
  else
    warn "$label"
    ISSUES=$((ISSUES + 1))
  fi
}

java_is_21() {
  local version
  local pattern='version "21([.-]|")'

  version="$(java -version 2>&1)" || return 1
  [[ "$version" =~ $pattern ]]
}

java_home_valid() {
  local java_bin

  java_bin="$(command -v java)" || return 1

  [[ -n "${JAVA_HOME:-}" &&
     -x "$JAVA_HOME/bin/java" &&
     "$JAVA_HOME/bin/java" -ef "$java_bin" ]]
}

zinit_available() {
  local prefix="${HOMEBREW_PREFIX:-}"

  [[ -n "$prefix" && -r "$prefix/opt/zinit/zinit.zsh" ]] ||
    [[ -r "/usr/share/zinit/zinit.zsh" ]] ||
    [[ -r "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]]
}

git_identity_configured() {
  local name
  local email

  name="$(git config --global --get user.name 2>/dev/null)" || return 1
  email="$(git config --global --get user.email 2>/dev/null)" || return 1

  [[ -n "$name" && -n "$email" ]]
}

main() {
  if (( $# > 1 )); then
    fail "Usage: $(basename "$0") [fox|wolf|dog|tux]"
  fi

  local profile="${1:-}"

  if [[ -z "$profile" ]]; then
    profile="$(hostname -s)"
    profile="${profile##*-}"

    case "$profile" in
      fox|wolf|dog|tux) ;;
      *) profile="common" ;;
    esac
  fi

  case "$profile" in
    fox|wolf|dog) require_macos ;;
    tux) require_linux ;;
    common) ;;
    *) fail "Unknown host profile: $profile" ;;
  esac

  log "Checking development environment"
  echo "Profile: $profile"
  echo "Operating system: $(uname -s)"
  echo "Architecture: $(uname -m)"

  # --- CLI tools ---
  log "Checking executable commands"

  local -a commands=(
    git jq node mvn java javac pipx
    podman podman-compose
    zsh starship stow
    bat eza fastfetch fd rg shellcheck
    tldr scc zoxide gitleaks
    fzf navi nvim
  )

  if is_macos; then
    commands+=(brew trash)
  elif is_linux; then
    commands+=(pacman paru trash-put)
  else
    fail "Unsupported operating system"
  fi

  case "$profile" in
    fox|tux)
      commands+=(ffmpeg ruby gem bundle jekyll)
      ;;
  esac

  case "$profile" in
    wolf|dog|tux)
      commands+=(kubectl)
      ;;
  esac

  local cmd
  for cmd in "${commands[@]}"; do
    check "$cmd available in PATH" have "$cmd"
  done

  # --- Environment ---
  log "Checking shell and development environment"

  local login_shell="${SHELL:-}"

  check "Zsh configured as login shell" \
    test "${login_shell##*/}" = "zsh"

  check "Zinit available" zinit_available
  check "Java 21 active" java_is_21
  check "JAVA_HOME matches active Java" java_home_valid
  check "Git identity configured" git_identity_configured

  # --- Dotfiles ---
  log "Checking managed dotfiles"

  local -a files=(
    zsh/.zshrc
    zsh/.config/zsh/env.zsh
    zsh/.config/zsh/zinit.zsh
    zsh/.config/zsh/options.zsh
    zsh/.config/zsh/tools.zsh
    zsh/.config/zsh/aliases.zsh
    git/.gitconfig
    starship/.config/starship.toml
    ghostty/.config/ghostty/config
  )

  local file
  local relative_path

  for file in "${files[@]}"; do
    relative_path="${file#*/}"

    check "$relative_path linked correctly" \
      test "$HOME/$relative_path" -ef "$ROOT_DIR/stow/$file"
  done

  # --- Summary ---
  log "Diagnostic summary"

  if (( ISSUES > 0 )); then
    warn "$ISSUES issues detected"
    return 1
  fi

  ok "All environment checks passed"
}

main "$@"
