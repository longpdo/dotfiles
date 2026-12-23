# Dotfiles

Shared shell and application configurations for macOS and Linux, managed using [GNU Stow](https://www.gnu.org/software/stow/).

## Configuration Packages

| Package | Description |
| --- | --- |
| [`zsh/`](zsh/) | Shell configuration, plugins, aliases and environment |
| [`git/`](git/) | Git configuration |
| [`ghostty/`](ghostty/) | Terminal emulator configuration |
| [`starship/`](starship/) | Cross-platform shell prompt |

## Usage

Apply all configurations from the repository root:

```bash
./stow/stow-all.sh
```

Preview changes without modifying the filesystem:

```bash
./stow/stow-all.sh --dry-run
```

> [!IMPORTANT]
> Existing configuration files may conflict with Stow-managed symbolic links. Back up conflicting files and resolve them manually before applying the dotfiles.

## Zsh

The Zsh configuration is shared between macOS and Linux.

It uses a modular configuration with platform-specific environment settings and [Zinit](https://github.com/zdharma-continuum/zinit) for plugin management.

Features include:

- Autosuggestions and syntax highlighting
- History substring and multi-word search
- FZF integration
- Zoxide integration
- Starship prompt
- Custom aliases and shell functions

## Ghostty

[Ghostty](https://ghostty.org/) uses a shared configuration across all hosts.

- Catppuccin Mocha color scheme
- JetBrainsMono Nerd Font
- Custom keyboard shortcuts
- Consistent cursor and window styling
- Shell integration

## Script Launcher

The custom `fzf-script-launcher` shell widget provides quick access to repository scripts.

**Keyboard shortcut:** `Ctrl + X`

![FZF script launcher](../img/fzf-script-launcher.gif)

The launcher uses `~/dev/dotfiles` as its default repository location.

Scripts are discovered recursively.

## Starship

[Starship](https://starship.rs/) provides a consistent shell prompt across macOS and Linux.

---

[Back to overview](../README.md)
