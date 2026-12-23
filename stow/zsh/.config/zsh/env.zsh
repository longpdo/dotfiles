# ------------------------------------------------------------
# OS detection
# ------------------------------------------------------------
IS_MAC=0
IS_LINUX=0

case "$OSTYPE" in
  darwin*) IS_MAC=1 ;;
  linux*)  IS_LINUX=1 ;;
esac

# ------------------------------------------------------------
# Homebrew (macOS only)
# ------------------------------------------------------------
if (( IS_MAC )); then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  elif command -v brew >/dev/null 2>&1; then
    eval "$(brew shellenv)"
  fi
fi

# ------------------------------------------------------------
# PATH (use zsh path array; auto-dedup)
# ------------------------------------------------------------
typeset -U path PATH

# User bins
path=(
  "$HOME/.local/bin"
  $path
)

# ------------------------------------------------------------
# Homebrew tool bins (macOS only)
# ------------------------------------------------------------
if (( IS_MAC )) && [[ -n "${HOMEBREW_PREFIX:-}" ]]; then

  # fzf
  if [[ -d "$HOMEBREW_PREFIX/opt/fzf/bin" ]]; then
    path=("$HOMEBREW_PREFIX/opt/fzf/bin" $path)
  fi

  # Ruby
  if [[ -x "$HOMEBREW_PREFIX/opt/ruby/bin/ruby" ]]; then
    path=("$HOMEBREW_PREFIX/opt/ruby/bin" $path)

    # RubyGems executables (Jekyll, Bundler, etc.)
    ruby_gem_bin="$(ruby -r rubygems -e 'puts Gem.bindir')"

    if [[ -d "$ruby_gem_bin" ]]; then
      path=("$ruby_gem_bin" $path)
    fi

    unset ruby_gem_bin
  fi

  # Java 21
  if [[ -d "$HOMEBREW_PREFIX/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home" ]]; then
    export JAVA_HOME="$HOMEBREW_PREFIX/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
    path=("$JAVA_HOME/bin" $path)
  fi

fi

# ------------------------------------------------------------
# Linux tool bins (Linux only)
# ------------------------------------------------------------
if (( IS_LINUX )); then

  # RubyGems executables (Jekyll, Bundler, etc.)
  if command -v ruby >/dev/null 2>&1; then
    ruby_gem_bin="$(ruby -r rubygems -e 'puts Gem.user_dir')/bin"

    if [[ -d "$ruby_gem_bin" ]]; then
      path=("$ruby_gem_bin" $path)
    fi

    unset ruby_gem_bin
  fi

  # Java 21
  if [[ -d /usr/lib/jvm/java-21-openjdk ]]; then
    export JAVA_HOME="/usr/lib/jvm/java-21-openjdk"
    path=("$JAVA_HOME/bin" $path)
  fi

fi

export PATH

# ------------------------------------------------------------
# Variables
# ------------------------------------------------------------
if command -v nvim >/dev/null 2>&1; then
  export EDITOR='nvim'
else
  export EDITOR='vim'
fi

export VISUAL='nano'
