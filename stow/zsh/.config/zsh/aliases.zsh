# ------------------------------------------------------------
# Navigation
# ------------------------------------------------------------
alias .='cd ..'
alias ..='cd ../..'
alias ...='cd ../../..'
alias ....='cd ../../../..'

# Better cd
if command -v zoxide >/dev/null 2>&1; then
  alias cd='zd'

  zd() {
    if (( $# == 0 )); then
      builtin cd "$HOME"
    elif [[ "$1" == "-" || -d "$1" ]]; then
      builtin cd "$@"
    else
      z "$@" && printf "\U000F17A9 " && pwd
    fi
  }
fi

# Automatically list directory contents
chpwd() {
  ls
}

# ------------------------------------------------------------
# Better alternatives
# ------------------------------------------------------------
if command -v eza >/dev/null 2>&1; then
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'
fi

alias lsa='ls -a'

if command -v bat >/dev/null 2>&1; then
  alias cat='bat --paging=never'
fi

if (( IS_MAC )) && command -v trash >/dev/null 2>&1; then
  alias rm='trash -v'
elif (( IS_LINUX )) && command -v trash-put >/dev/null 2>&1; then
  alias rm='trash-put -v'
fi

if command -v nvim >/dev/null 2>&1; then
  alias v='nvim'
  alias vi='nvim'
  alias vim='nvim'
fi

alias cp='cp -v'
alias mv='mv -v'
alias whereami='pwd'

# ------------------------------------------------------------
# Shortcuts
# ------------------------------------------------------------
alias fuck='sudo !!'
alias finder='open .'

if command -v fzf >/dev/null 2>&1; then
  if command -v bat >/dev/null 2>&1; then
    alias ff="fzf --preview 'bat --style=numbers --color=always -- {}'"
  else
    alias ff='fzf'
  fi
fi

open() {
  if (( IS_MAC )); then
    command open "$@"
  elif (( IS_LINUX )) && command -v xdg-open >/dev/null 2>&1; then
    command xdg-open "$@" >/dev/null 2>&1 &
  else
    echo "No supported opener available" >&2
    return 1
  fi
}

# ------------------------------------------------------------
# Git
# ------------------------------------------------------------
alias g='git'
alias gcm='git commit -m'
alias gcam='git commit -a -m'
alias gcad='git commit -a --amend'

# ------------------------------------------------------------
# Create directory and enter it
# ------------------------------------------------------------
mkd() {
  if (( $# != 1 )); then
    echo "Usage: mkd <directory>" >&2
    return 1
  fi

  mkdir -p -- "$1" && builtin cd "$1"
}

# ------------------------------------------------------------
# Run command in another directory
# ------------------------------------------------------------
in() (
  if (( $# < 2 )); then
    echo "Usage: in <dir|zoxide-query> <command...>" >&2
    return 1
  fi

  local target="$1"
  shift

  if [[ -d "$target" ]]; then
    builtin cd "$target" || return 1
  elif command -v z >/dev/null 2>&1; then
    z "$target" || return 1
  else
    echo "No such directory and no zoxide available" >&2
    return 1
  fi

  "$@"
)

# ------------------------------------------------------------
# Search file contents with ripgrep and fzf
# ------------------------------------------------------------
fif() {
  if (( $# == 0 )); then
    echo "Usage: fif <search-term>" >&2
    return 1
  fi

  if ! command -v rg >/dev/null 2>&1 ||
     ! command -v fzf >/dev/null 2>&1; then
    echo "fif requires ripgrep and fzf" >&2
    return 1
  fi

  local q="$*"

  rg --files-with-matches --no-messages --ignore-case -- "$q" |
    FIF_QUERY="$q" fzf --preview \
      'rg --ignore-case --color=always --context 10 -- "$FIF_QUERY" {}'
}

# ------------------------------------------------------------
# Interactive zoxide navigation
# ------------------------------------------------------------
jj() {
  if ! command -v zoxide >/dev/null 2>&1 ||
     ! command -v fzf >/dev/null 2>&1; then
    echo "jj requires zoxide and fzf" >&2
    return 1
  fi

  local dir
  dir="$(zoxide query --list | fzf)" || return 1

  [[ -n "$dir" ]] || return 1
  builtin cd "$dir"
}

# ------------------------------------------------------------
# Script launcher (CTRL-X)
# ------------------------------------------------------------
fzf-script-launcher() {
  local scripts_path="${DOTFILES_DIR:-$HOME/dev/dotfiles}"
  local selected

  if [[ ! -d "$scripts_path" ]]; then
    zle -M "Dotfiles directory not found: $scripts_path"
    return 1
  fi

  local -a preview_opts=()

  if command -v bat >/dev/null 2>&1; then
    preview_opts=(
      --preview
      'bat --style=grid --color=always --paging=never -- {}'
    )
  fi

  selected="$(
    rg --files -t sh "$scripts_path" |
      fzf --height 40% "${preview_opts[@]}" -q "$LBUFFER"
  )" || return 0

  [[ -n "$selected" ]] || return 0

  LBUFFER="${(q)selected}"
  zle redisplay
}

if command -v rg >/dev/null 2>&1 &&
   command -v fzf >/dev/null 2>&1; then
  zle -N fzf-script-launcher
  bindkey '^X' fzf-script-launcher
fi
