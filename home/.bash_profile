# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:$HOME/.docker/bin"
# End of Docker Desktop section.

# .bash_profile -*- mode: sh -*-
# Login-shell environment (migrated from ~/.config/fish/config.fish + conf.d)

# Homebrew
export HOMEBREW_PREFIX=/opt/homebrew HOMEBREW_CELLAR=/opt/homebrew/Cellar HOMEBREW_REPOSITORY=/opt/homebrew
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
[ -z "${MANPATH-}" ] || { export MANPATH="${MANPATH%"${MANPATH##*[!:]}"}"; export MANPATH=":${MANPATH#"${MANPATH%%[!:]*}"}"; }
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"

# Shared login settings (cargo env, ~/.local/bin)
if [[ -f ~/.profile ]]; then
  source ~/.profile
fi

# Rust (rustup) — also sourced by ~/.profile; harmless if repeated
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Unity CLI
[[ -f "$HOME/.unity/env" ]] && . "$HOME/.unity/env"

# Google Cloud SDK
case ":$PATH:" in
  *":$HOME/google-cloud-sdk/bin:"*) ;;
  *) [[ -d $HOME/google-cloud-sdk/bin ]] && export PATH="$HOME/google-cloud-sdk/bin:$PATH" ;;
esac

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# ~/.local/bin (was fish_user_paths)
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Silence macOS "default interactive shell is now zsh" banner
export BASH_SILENCE_DEPRECATION_WARNING=1

[[ -f ~/.bash_profile.local ]] && source ~/.bash_profile.local

# Load interactive settings
if [[ -f ~/.bashrc ]]; then
  source ~/.bashrc
fi

# Pace dev builds keep one code signature across rebuilds (app/scripts/mac-dev)
export MAC_APP_SIGN="Pace Dev"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Unity CLI
if [ -f "/Users/thiagoarmede/.unity/env" ]; then . "/Users/thiagoarmede/.unity/env"; fi

# Blood
export PATH="$HOME/.blood/bin:$PATH"
