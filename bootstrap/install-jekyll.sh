#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

main() {
  require_macos

  if ! brew list --formula ruby >/dev/null 2>&1; then
    echo "Ruby is not installed. Run install-ruby.sh first." >&2
    exit 1
  fi

  local ruby_prefix
  local gem_bindir

  ruby_prefix="$(brew --prefix ruby)"
  export PATH="$ruby_prefix/bin:$PATH"

  gem_bindir="$(ruby -r rubygems -e 'puts Gem.bindir')"
  export PATH="$gem_bindir:$PATH"

  log "Ensuring Jekyll toolchain is installed"

  local gem_name
  for gem_name in bundler jekyll; do
    if gem list --installed --exact "$gem_name" >/dev/null; then
      ok "$gem_name is already installed"
    else
      log "Installing $gem_name"
      gem install "$gem_name" --no-document
    fi
  done

  ok "Jekyll toolchain bootstrap complete"
}

main "$@"
