# Bootstrap

Host-specific bootstrapping, software installation and operating system configuration.

## Prerequisites

- Bash
- Git
- Internet connection
- Administrator privileges where required

## Host Bootstrap

Run the bootstrap script corresponding to the target machine:

| Host | Bootstrap |
| --- | --- |
| `fox` | `./bootstrap/bootstrap-fox.sh` |
| `wolf` | `./bootstrap/bootstrap-wolf.sh` |
| `dog` | `./bootstrap/bootstrap-dog.sh` |
| `tux` | `./bootstrap/bootstrap-tux.sh` |

All commands in this documentation are intended to be executed from the repository root.

Each host maintains its own explicit software installation list.

> [!IMPORTANT]
> Do not run the entire bootstrap as root.

### macOS

Software is installed using [Homebrew](https://brew.sh/).

If the Xcode Command Line Tools are missing, the Homebrew installer initiates their installation. Complete the installation before running the bootstrap again.

Administrator privileges are optional for the bootstrap itself, although individual installations may require them.

### Linux

Linux support targets [CachyOS](https://cachyos.org/) with KDE Plasma.

- Pacman for repository packages
- Paru for AUR packages

The bootstrap performs a full system update before installing additional packages. AUR installations remain interactive.

Administrator privileges are required.

> [!WARNING]
> Linux support is currently experimental and pending validation on the target machine.

## Software Installation

Individual installers are located in [`install/`](install/).

They can also be executed independently:

```bash
./bootstrap/install/install-git.sh
./bootstrap/install/install-ghostty.sh
./bootstrap/install/install-neovim.sh
./bootstrap/install/install-openjdk21.sh
```

Where possible, installers support both macOS and Linux through operating system detection and shared package management helpers.

Platform-specific software is handled by dedicated installers.

## System Configuration

Operating system settings are maintained separately from software installation in [`configure/`](configure/).

### macOS

```bash
./bootstrap/configure/configure-macos.sh
```

Configures general system preferences, keyboard, mouse, trackpad, Dock, Finder, screenshots, security and login settings.

Administrator settings can be skipped.

Some security settings require Full Disk Access for the terminal application.

### Linux

```bash
./bootstrap/configure/configure-linux.sh
```

Provides a similar desktop experience to macOS while retaining native KDE Plasma functionality.

Log out and back in after applying the configuration.

> [!WARNING]
> Review the script before execution, especially its system and security settings.

### VM User Configuration

```bash
./bootstrap/configure/configure-wolf-users.sh
```

This script is specific to the Wolf development VM and is also called by its bootstrap script.

## Script Conventions

Bootstrap and installation scripts generally use:

- Bash with strict mode
- Shared logging and validation functions
- Operating system detection
- Explicit prerequisite checks
- Administrator privilege management
- A dedicated `main` function
- ShellCheck source directives

Installers should be safe to run repeatedly wherever possible.

Host-specific installation lists remain explicit to keep the bootstrap process transparent and easy to customize.

Shared helpers are located in [`lib/`](../lib/).

See the [utility scripts documentation](../scripts/README.md) for script validation.

---

[Back to overview](../README.md)
