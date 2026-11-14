_cd_stack=()

cd() {
  if [[ $# -eq 1 && $1 =~ ^-[1-9]+$ ]]; then
    local -i index=${1#-}
    if ((index >= ${#_cd_stack[@]})); then
      echo "cd: no such entry in dir stack" >&2
      return 1
    fi
    set -- "${_cd_stack[index]}"
  fi
  [[ ${_cd_stack[0]-} == "$PWD" ]] || _cd_stack=("$PWD" "${_cd_stack[@]}")
  builtin cd "$@" && _cd_stack=("$PWD" "${_cd_stack[@]}")
  local status=$? i
  for ((i = ${#_cd_stack[@]} - 1; i >= 1; i--)); do
    [[ ${_cd_stack[0]} == "${_cd_stack[i]}" ]] && unset -v '_cd_stack[i]'
  done
  _cd_stack=("${_cd_stack[@]}")
  return "$status"
}

alias -- -='cd -'
alias cd..='cd ../'
alias ..='cd ../'
alias ...='cd ../../'
alias .3='cd ../../../'
alias .4='cd ../../../../'
alias .5='cd ../../../../../'
alias .6='cd ../../../../../../'
alias 1='cd -'
alias 2='cd -2'
alias 3='cd -3'
alias 4='cd -4'
alias 5='cd -5'
alias 6='cd -6'
alias 7='cd -7'
alias 8='cd -8'
alias 9='cd -9'

alias ls='ls --color=auto'
alias l='ls -lha'
alias la='ls -lhA'
alias ll='ls -lAFh'
alias lsa='ls -lha'
alias cp='cp -iv'
alias mv='mv -iv'
alias mkdir='mkdir -pv'
alias md='mkdir -p'
alias rd='rmdir'
alias less='less -FSRXc'
alias wget='wget -c'
alias grep='grep --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn}'
alias egrep='grep -E --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn}'
alias fgrep='grep -F --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn}'

alias _='sudo'
alias please='sudo'
alias c='clear'
alias po='popd'
alias afind='ack -il'
alias path='echo -e ${PATH//:/\\n}'
alias src='source ~/.bashrc'
alias show_options='shopt'
alias cic='bind "set completion-ignore-case on"'
alias fix_stty='stty sane'
alias fix_term='echo -e "\033c"'
