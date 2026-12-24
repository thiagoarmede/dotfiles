case $- in
  *i*) ;;
    *) return;;
esac

((BASH_VERSINFO[0] >= 5)) || return

HISTSIZE=100000
HISTFILESIZE=200000
HISTCONTROL=ignoreboth:erasedups
HISTIGNORE='exit:ls:bg:fg:history:clear'
HISTTIMEFORMAT='%F %T '
CDPATH=.
export PAGER=less LESS=-R LSCOLORS=Gxfxcxdxdxegedabagacad

shopt -s autocd cdable_vars cdspell dirspell extglob globstar histappend histreedit histverify lithist
shopt -u hostcomplete
set -o noclobber

bind 'set completion-ignore-case on'
bind 'set show-all-if-ambiguous on'
bind 'set colored-stats on'
bind 'set mark-symlinked-directories on'
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'
bind '" ": magic-space'

for _bash_config in aliases git bashmarks completion prompt; do
  source ~/.config/bash/$_bash_config.bash
done
unset _bash_config

if [[ $BASH == /opt/homebrew/* && -f ~/.config/bash/fastline/fastline.so ]] && enable -f ~/.config/bash/fastline/fastline.so fastline; then
  bind '"\e[C": fastline-forward-char'
  bind '"\eOC": fastline-forward-char'
  bind '"\C-f": fastline-forward-char'
  bind '"\C-e": fastline-end-of-line'
  bind '"\e[F": fastline-end-of-line'
  bind '"\eOF": fastline-end-of-line'
  bind '"\ef": fastline-forward-word'
  bind '"\e[1;3C": fastline-forward-word'
  bind '"\e[1;5C": fastline-forward-word'
  bind '"\C-m": fastline-accept-line'
  bind '"\C-j": fastline-accept-line'
  bind '"\C-i": fastline-complete'
fi

# Unity CLI
if [ -f "/Users/thiagoarmede/.unity/env" ]; then . "/Users/thiagoarmede/.unity/env"; fi
