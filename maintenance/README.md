# Maintenance

Platform-specific system, package and shell plugin updates.

## Usage

Run all maintenance tasks for the current operating system:

```bash
./maintenance/update-all.sh
```

Run the script as a regular user. Administrator privileges are requested where required.

## Available Scripts

| Script | Description |
| --- | --- |
| [`update-all.sh`](update-all.sh) | Run platform-specific maintenance |
| [`update-macos.sh`](update-macos.sh) | Update macOS |
| [`update-brew.sh`](update-brew.sh) | Update Homebrew formulae and casks |
| [`update-pacman.sh`](update-pacman.sh) | Update Linux system packages |
| [`update-aur.sh`](update-aur.sh) | Update AUR packages |
| [`update-zinit.sh`](update-zinit.sh) | Update Zsh plugins |

## Execution Order

| macOS | Linux |
| --- | --- |
| macOS updates | Pacman updates |
| Homebrew updates | AUR updates |
| Zinit updates | Zinit updates |

AUR updates are skipped if Pacman updates fail.

Failed maintenance tasks are reported at the end of the run. No automatic reboot is performed.

---

[Back to overview](../README.md)
