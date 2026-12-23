#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

main() {
  require_non_root

  local gem_bindir
  local gem_name
  local -a gem_args=(--no-document)

  if is_macos; then
    brew_init

    if ! brew list --formula ruby >/dev/null 2>&1; then
      fail "Ruby is not installed. Run install-ruby.sh first."
    fi

    local ruby_prefix

    ruby_prefix="$(brew --prefix ruby)"
    export PATH="$ruby_prefix/bin:$PATH"

    gem_bindir="$(ruby -r rubygems -e 'puts Gem.bindir')"

  elif is_linux; then
    if ! pacman -Q ruby >/dev/null 2>&1; then
      fail "Ruby is not installed. Run install-ruby.sh first."
    fi

    gem_bindir="$(ruby -r rubygems -e 'puts Gem.user_dir')/bin"
    gem_args+=(--user-install)

  else
    fail "Unsupported operating system"
  fi

  export PATH="$gem_bindir:$PATH"

  log "Ensuring Jekyll toolchain is installed"

  for gem_name in bundler jekyll; do
    if gem list --installed --exact "$gem_name" >/dev/null; then
      ok "$gem_name is already installed"
    else
      log "Installing $gem_name"
      gem install "$gem_name" "${gem_args[@]}"
    fi
  done

  ok "Jekyll toolchain bootstrap complete"
}

main "$@"
