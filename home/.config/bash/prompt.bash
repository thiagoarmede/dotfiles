_prompt_git=/Library/Developer/CommandLineTools/usr/bin/git
[[ -x $_prompt_git ]] || _prompt_git=git

_prompt_find_git_dir() {
  local dir=$PWD line
  while :; do
    if [[ -d $dir/.git ]]; then
      _prompt_git_dir=$dir/.git
      return 0
    fi
    if [[ -f $dir/.git ]]; then
      read -r line <"$dir/.git"
      line=${line#gitdir: }
      [[ $line == /* ]] || line=$dir/$line
      _prompt_git_dir=$line
      return 0
    fi
    [[ -z $dir ]] && return 1
    dir=${dir%/*}
  done
}

_prompt_git_segment() {
  _prompt_git_info=
  _prompt_find_git_dir || return
  local head branch
  read -r head <"$_prompt_git_dir/HEAD" 2>/dev/null || return
  if [[ $head == 'ref: refs/heads/'* ]]; then
    branch=${head#ref: refs/heads/}
  else
    branch=${head:0:7}
  fi
  local state='✔'
  if [[ -n $("$_prompt_git" --no-optional-locks status --porcelain 2>/dev/null) ]]; then
    state=' \[\e[0;31m\]✗'
  fi
  _prompt_git_info="±\[\e[0;32m\]|${branch}${state}\[\e[0;32m\]|"
}

_prompt_update() {
  local status=$?
  history -a
  local arrow_color='\[\e[32;1m\]'
  ((status == 0)) || arrow_color='\[\e[31;1m\]'
  local venv=
  [[ -n ${VIRTUAL_ENV-} ]] && venv="(${VIRTUAL_ENV##*/}) "
  [[ -n ${CONDA_DEFAULT_ENV-} ]] && venv+="(${CONDA_DEFAULT_ENV}) "
  _prompt_git_segment
  PS1="\[\e[34;1m\]\D{%I:%M:%S} \[\e[0;37m\]${venv}\[\e[0;1;37m\]\u@\h \[\e[36;1m\]\W ${_prompt_git_info}${arrow_color}→ \[\e[0m\]"
}

PROMPT_COMMAND=_prompt_update
