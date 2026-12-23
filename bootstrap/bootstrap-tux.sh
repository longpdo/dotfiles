#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

main() {
  require_linux
  require_non_root

  log "Starting Linux:tux bootstrap"

  sudo_init required
  pacman_init

  # --- System prerequisites ---
  log "Updating system packages"
  sudo -n pacman -Syu

  pacman_ensure "base-devel"
  pacman_ensure "zsh"
  run "$SCRIPT_DIR/install/install-git.sh"                          # VCS
  pacman_ensure "paru"

  # --- Dev Packages ---
  run "$SCRIPT_DIR/install/install-jq.sh"                           # JSON processor
  run "$SCRIPT_DIR/install/install-kubernetes-cli.sh"               # kubectl
  run "$SCRIPT_DIR/install/install-node.sh"                         # JavaScript runtime
  run "$SCRIPT_DIR/install/install-openjdk21.sh"                    # OpenJDK 21
  run "$SCRIPT_DIR/install/install-maven.sh"                        # Java build tool
  run "$SCRIPT_DIR/install/install-pipx.sh"                         # isolated python apps
  run "$SCRIPT_DIR/install/install-podman.sh"                       # docker
  run "$SCRIPT_DIR/install/install-podman-compose.sh"               # docker compose
  run "$SCRIPT_DIR/install/install-ruby.sh"                         # Ruby runtime
  run "$SCRIPT_DIR/install/install-jekyll.sh"                       # static site generator

  # --- Terminal Environment packages ---
  run "$SCRIPT_DIR/install/install-font-jetbrains-mono-nerd.sh"     # Jetbrains Nerd Font
  run "$SCRIPT_DIR/install/install-starship.sh"                     # better terminal prompt
  run "$SCRIPT_DIR/install/install-stow.sh"                         # symlink dotfiles
  run "$SCRIPT_DIR/install/install-zinit.sh"                        # zsh plugins

  # --- CLI tools ---
  run "$SCRIPT_DIR/install/install-bat.sh"                          # better cat
  run "$SCRIPT_DIR/install/install-eza.sh"                          # better ls
  run "$SCRIPT_DIR/install/install-fastfetch.sh"                    # better neofetch
  run "$SCRIPT_DIR/install/install-fd.sh"                           # better fd
  run "$SCRIPT_DIR/install/install-ffmpeg.sh"                       # multimedia processing
  run "$SCRIPT_DIR/install/install-gitleaks.sh"                     # secret scanner
  run "$SCRIPT_DIR/install/install-ripgrep.sh"                      # better grep
  run "$SCRIPT_DIR/install/install-shellcheck.sh"                   # script linter
  run "$SCRIPT_DIR/install/install-tealdeer.sh"                     # better tldr
  run "$SCRIPT_DIR/install/install-trash.sh"                        # less fatal rm
  run "$SCRIPT_DIR/install/install-scc.sh"                          # better loc
  run "$SCRIPT_DIR/install/install-zoxide.sh"                       # better cd

  # --- TUI tools ---
  run "$SCRIPT_DIR/install/install-fzf.sh"                          # fuzzy finder
  run "$SCRIPT_DIR/install/install-navi.sh"                         # interactive cheatsheet tool
  run "$SCRIPT_DIR/install/install-neovim.sh"                       # better vim

  # --- GUI apps ---
  run "$SCRIPT_DIR/install/install-bitwarden.sh"                    # password manager
  # run "$SCRIPT_DIR/install/install-brave.sh"                        # browser
  run "$SCRIPT_DIR/install/install-bruno.sh"                        # API client
  run "$SCRIPT_DIR/install/install-firefox-developer-edition.sh"    # browser
  run "$SCRIPT_DIR/install/install-ghostty.sh"                      # terminal
  run "$SCRIPT_DIR/install/install-google-chrome.sh"                # browser
  run "$SCRIPT_DIR/install/install-haruna.sh"                       # media player
  run "$SCRIPT_DIR/install/install-intellij-idea.sh"                # IDE
  run "$SCRIPT_DIR/install/install-localsend.sh"                    # file sharing
  run "$SCRIPT_DIR/install/install-ark.sh"                          # better unarchiver
  # run "$SCRIPT_DIR/install/install-obs.sh"                          # screen recorder
  run "$SCRIPT_DIR/install/install-obsidian.sh"                     # notes
  run "$SCRIPT_DIR/install/install-portfolioperformance.sh"         # asset allocation tracker
  run "$SCRIPT_DIR/install/install-tailscale.sh"                    # vpn
  run "$SCRIPT_DIR/install/install-zed.sh"                          # text editor

  # --- Dotfiles ---
  run "$SCRIPT_DIR/../stow/stow-all.sh"

  log "END of bootstrap"
}

main "$@"
