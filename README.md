# dotfiles

My personal development environment, system configuration and utility scripts for macOS and Linux.

[![Open Issues](https://badgen.net/github/open-issues/longpdo/dotfiles)](https://github.com/longpdo/dotfiles/issues)
[![License](https://badgen.net/github/license/longpdo/dotfiles)](LICENSE)

## Supported Hosts

| Host | Operating System | Purpose |
| --- | --- | --- |
| `fox` | macOS | Personal Mac |
| `wolf` | macOS | Development VM |
| `dog` | macOS | Work Mac |
| `tux` | CachyOS / KDE Plasma | Personal Linux |

## Features

- Host-specific bootstrapping
- Cross-platform software installers
- Native macOS and KDE Plasma configuration
- Shared Zsh, Ghostty, Git and Starship configurations
- Dotfiles management with GNU Stow
- System and package maintenance
- Interactive script launcher powered by FZF

## Repository Structure

| Directory | Description |
| --- | --- |
| [`bootstrap/`](bootstrap/README.md) | Software installation and system configuration |
| `lib/` | Shared script libraries |
| [`maintenance/`](maintenance/README.md) | System and package updates |
| [`scripts/`](scripts/README.md) | Utility scripts |
| [`stow/`](stow/README.md) | Shared application and shell configurations |

## Getting Started

```bash
mkdir -p ~/dev
git clone https://github.com/longpdo/dotfiles.git ~/dev/dotfiles
cd ~/dev/dotfiles
```

Run the bootstrap script corresponding to the target host:

```bash
./bootstrap/bootstrap-{name}.sh
```

> [!IMPORTANT]
> This repository is tailored to my personal workflow and machines. Review the scripts before execution and do not run the entire bootstrap as root.

> [!WARNING]
> Linux support is currently experimental.

See the [bootstrap documentation](bootstrap/README.md) for prerequisites, individual installers and system configuration.

## Quick Reference

```bash
# Apply dotfiles
./stow/stow-all.sh

# Preview dotfiles changes
./stow/stow-all.sh --dry-run

# Run maintenance
./maintenance/update-all.sh

# Validate shell scripts
./scripts/lint-scripts.sh
```

## Script Launcher

Quickly browse and execute repository scripts using FZF.

**Keyboard shortcut:** `Ctrl + X`

![FZF script launcher](img/fzf-script-launcher.gif)

## License

Distributed under the MIT License. See [LICENSE](LICENSE) for more information.
