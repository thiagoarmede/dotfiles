_load_bash_completion() {
  complete -r -D
  local script=/opt/homebrew/etc/profile.d/bash_completion.sh
  [[ -r $script ]] || return 1
  source "$script"
  return 124
}
complete -D -F _load_bash_completion
