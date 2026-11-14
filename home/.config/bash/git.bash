declare -gA _git_completion_targets=()

#
# Functions
#

# The name of the current branch
# Back-compatibility wrapper for when this function was defined here in
# the plugin, before being pulled in to core lib/git.zsh as git_current_branch()
# to fix the core -> git plugin dependency.
function current_branch() {
  git_current_branch
}
# The list of remotes
function current_repository() {
  if ! command git rev-parse --is-inside-work-tree &> /dev/null; then
    return
  fi
  echo $(command git remote -v | cut -d':' -f 2)
}
# Warn if the current branch is a WIP
function work_in_progress() {
  if $(git log -n 1 2>/dev/null | grep -q -c "\-\-wip\-\-"); then
    printf '%s\n' "WIP!!"
  fi
}

# Check for develop and similarly named branches
function git_develop_branch() {
  command git rev-parse --git-dir &>/dev/null || return
  local branch
  for branch in dev devel development; do
    if command git show-ref -q --verify refs/heads/"$branch"; then
      printf '%s\n' "$branch"
      return
    fi
  done
  printf '%s\n' develop
}

# Check if main exists and use instead of master
function git_main_branch() {
  command git rev-parse --git-dir &>/dev/null || return
  local ref
  for ref in refs/{heads,remotes/{origin,upstream}}/{main,trunk,mainline,default}; do
    if command git show-ref -q --verify "$ref"; then
      printf '%s\n' "${ref##*/}"
      return
    fi
  done
  printf '%s\n' master
}

#
# Aliases
#
# From Oh-My-Zsh:
# https://github.com/ohmyzsh/ohmyzsh/blob/f36c6db0eac17b022eee87411e6996a5f5fc8457/plugins/git/git.plugin.zsh
#

alias g='command git'

alias ga='command git add'
_git_completion_targets[ga]=_git_add
alias gaa='command git add --all'
_git_completion_targets[gaa]=_git_add
alias gapa='command git add --patch'
_git_completion_targets[gapa]=_git_add
alias gau='command git add --update'
_git_completion_targets[gau]=_git_add
alias gav='command git add --verbose'
_git_completion_targets[gav]=_git_add
alias gwip='command git add -A; command git rm $(git ls-files --deleted) 2> /dev/null; command git commit --no-verify --no-gpg-sign --message "--wip-- [skip ci]"'

alias gam='command git am'
_git_completion_targets[gam]=_git_am
alias gama='command git am --abort'
_git_completion_targets[gama]=_git_am
alias gamc='command git am --continue'
_git_completion_targets[gamc]=_git_am
alias gamscp='command git am --show-current-patch'
_git_completion_targets[gamscp]=_git_am
alias gams='command git am --skip'
_git_completion_targets[gams]=_git_am

alias gap='command git apply'
_git_completion_targets[gap]=_git_apply
alias gapt='command git apply --3way'
_git_completion_targets[gapt]=_git_apply

alias gbl='command git blame -b -w'

alias gb='command git branch'
_git_completion_targets[gb]=_git_branch
alias gbD='command git branch --delete --force'
_git_completion_targets[gbD]=_git_branch
alias gba='command git branch -a'
_git_completion_targets[gba]=_git_branch
alias gbd='command git branch -d'
_git_completion_targets[gbd]=_git_branch
alias gbda='command git branch --no-color --merged | command grep -vE "^([+*]|\s*($(git_main_branch)|$(git_develop_branch))\s*$)" | command xargs git branch --delete 2>/dev/null'
alias gbg='LANG=C command git branch -vv | grep ": gone\]"'
alias gbgD='LANG=C command git branch --no-color -vv | grep ": gone\]" | awk '"'"'{print $1}'"'"' | command xargs git branch -D'
alias gbgd='LANG=C command git branch --no-color -vv | grep ": gone\]" | awk '"'"'{print $1}'"'"' | command xargs git branch -d'
alias gbm='command git branch --move'
_git_completion_targets[gbm]=_git_branch
alias gbnm='command git branch --no-merged'
_git_completion_targets[gbnm]=_git_branch
alias gbr='command git branch --remote'
_git_completion_targets[gbr]=_git_branch
alias gbsc='command git branch --show-current'
_git_completion_targets[gbsc]=_git_branch
alias ggsup='command git branch --set-upstream-to="origin/$(git_current_branch)"'
_git_completion_targets[ggsup]=_git_branch

alias gbs='command git bisect'
_git_completion_targets[gbs]=_git_bisect
alias gbsb='command git bisect bad'
_git_completion_targets[gbsb]=_git_bisect
alias gbsg='command git bisect good'
_git_completion_targets[gbsg]=_git_bisect
alias gbsn='command git bisect new'
_git_completion_targets[gbsn]=_git_bisect
alias gbso='command git bisect old'
_git_completion_targets[gbso]=_git_bisect
alias gbsr='command git bisect reset'
_git_completion_targets[gbsr]=_git_bisect
alias gbss='command git bisect start'
_git_completion_targets[gbss]=_git_bisect

alias gcb='command git checkout -b'
_git_completion_targets[gcb]=_git_checkout
alias gcd='command git checkout "$(git_develop_branch)"'
_git_completion_targets[gcd]=_git_checkout
alias gcm='command git checkout "$(git_main_branch)"'
_git_completion_targets[gcm]=_git_checkout
alias gco='command git checkout'
_git_completion_targets[gco]=_git_checkout
alias gcor='command git checkout --recurse-submodules'
_git_completion_targets[gcor]=_git_checkout

alias gcp='command git cherry-pick'
_git_completion_targets[gcp]=_git_cherry_pick
alias gcpa='command git cherry-pick --abort'
_git_completion_targets[gcpa]=_git_cherry_pick
alias gcpc='command git cherry-pick --continue'
_git_completion_targets[gcpc]=_git_cherry_pick
alias gcps='command git cherry-pick -s'
_git_completion_targets[gcps]=_git_cherry_pick

alias gcl='command git clone --recursive'
_git_completion_targets[gcl]=_git_clone
function gccd() {
  command git clone --recurse-submodules "$@"
  local lastarg=$_
  [[ -d $lastarg ]] && cd "$lastarg" && return
  lastarg=${lastarg##*/}
  cd "${lastarg%.git}"
}
#compdef _git gccd=git-clone
_git_completion_targets[gccd]=_git_clone

alias gclean='command git clean -fd'
_git_completion_targets[gclean]=_git_clean

alias gc!='command git commit --verbose --amend'
_git_completion_targets[gc!]=_git_commit
alias gc='command git commit --verbose'
_git_completion_targets[gc]=_git_commit
alias gca!='command git commit --verbose --all --amend'
_git_completion_targets[gca!]=_git_commit
alias gca='command git commit --verbose --all'
_git_completion_targets[gca]=_git_commit
alias gcam='command git commit --all --message'
_git_completion_targets[gcam]=_git_commit
alias gcan!='command git commit --verbose --all --no-edit --amend'
_git_completion_targets[gcan!]=_git_commit
alias gcans!='command git commit --verbose --all --signoff --no-edit --amend'
_git_completion_targets[gcans!]=_git_commit
alias gcas='command git commit --all --signoff'
_git_completion_targets[gcas]=_git_commit
alias gcasm='command git commit --all --signoff --message'
_git_completion_targets[gcasm]=_git_commit
alias gcmsg='command git commit --message'
_git_completion_targets[gcmsg]=_git_commit
alias gcn!='command git commit --verbose --no-edit --amend'
_git_completion_targets[gcn!]=_git_commit
alias gcs='command git commit --gpg-sign'
_git_completion_targets[gcs]=_git_commit
alias gcsm='command git commit --signoff --message'
_git_completion_targets[gcsm]=_git_commit
alias gcss='command git commit --gpg-sign --signoff'
_git_completion_targets[gcss]=_git_commit
alias gcssm='command git commit --gpg-sign --signoff --message'
_git_completion_targets[gcssm]=_git_commit

alias gcf='command git config --list'
_git_completion_targets[gcf]=_git_config

alias gdct='command git describe --tags `git rev-list --tags --max-count=1`'

alias gd='command git diff'
_git_completion_targets[gd]=_git_diff
alias gdca='command git diff --cached'
_git_completion_targets[gdca]=_git_diff
alias gdcw='command git diff --cached --word-diff'
_git_completion_targets[gdcw]=_git_diff
alias gds='command git diff --staged'
_git_completion_targets[gds]=_git_diff
alias gdw='command git diff --word-diff'
_git_completion_targets[gdw]=_git_diff
alias gdup='command git diff @{upstream}'
_git_completion_targets[gdup]=_git_diff
function gdnolock() {
  command git diff "$@" ":(exclude)package-lock.json" ":(exclude)*.lock"
}
#compdef _git gdnolock=git-diff
_git_completion_targets[gdnolock]=_git_diff
function gdv {
  command git diff -w "$@" | view -
}
#compdef _git gdv=git-diff
_git_completion_targets[gdv]=_git_diff

alias gdt='command git diff-tree --no-commit-id --name-only -r'
_git_completion_targets[gdt]=_git_diff

alias gdtool='command git difftool -d'
_git_completion_targets[gdtool]=_git_difftool

alias gf='command git fetch'
_git_completion_targets[gf]=_git_fetch
alias gfa='command git fetch --all --prune'
_git_completion_targets[gfa]=_git_fetch
alias gfo='command git fetch origin'
# jobs=<n> was added in git 2.8
# alias gfa='git fetch --all --prune --jobs=10' \
_git_completion_targets[gfo]=_git_fetch

alias gg='command git gui citool'
alias gga='command git gui citool --amend'

alias ghh='command git help'
_git_completion_targets[ghh]=_git_help

alias glg='command git log --stat'
_git_completion_targets[glg]=_git_log
alias glgg='command git log --graph'
_git_completion_targets[glgg]=_git_log
alias glgga='command git log --graph --decorate --all'
_git_completion_targets[glgga]=_git_log
alias glgm='command git log --graph --max-count=10'
_git_completion_targets[glgm]=_git_log
alias glgp='command git log --stat -p'
_git_completion_targets[glgp]=_git_log
alias glo='command git log --oneline --decorate'
_git_completion_targets[glo]=_git_log
alias glod='command git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ad) %C(bold blue)<%an>%Creset"'
_git_completion_targets[glod]=_git_log
alias glods='command git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ad) %C(bold blue)<%an>%Creset" --date=short'
_git_completion_targets[glods]=_git_log
alias glog='command git log --oneline --decorate --graph'
_git_completion_targets[glog]=_git_log
alias gloga='command git log --oneline --decorate --graph --all'
_git_completion_targets[gloga]=_git_log
alias glol='command git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset"'
_git_completion_targets[glol]=_git_log
alias glola='command git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset" --all'
_git_completion_targets[glola]=_git_log
alias glols='command git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset" --stat'
_git_completion_targets[glols]=_git_log
# Pretty log messages
function _git_log_prettily(){
  if [[ $1 ]]; then
    command git log --pretty="$1"
  fi
}
alias glp='_git_log_prettily'
#compdef _git glp=git-log
_git_completion_targets[glp]=_git_log

alias gignored='command git ls-files -v | grep "^[[:lower:]]"'
alias gfg='command git ls-files | grep'

alias gm='command git merge'
_git_completion_targets[gm]=_git_merge
alias gma='command git merge --abort'
_git_completion_targets[gma]=_git_merge
alias gmom='command git merge "origin/$(git_main_branch)"'
_git_completion_targets[gmom]=_git_merge
alias gms='command git merge --squash'
_git_completion_targets[gms]=_git_merge
alias gmum='command git merge "upstream/$(git_main_branch)"'
_git_completion_targets[gmum]=_git_merge

alias gmt='command git mergetool --no-prompt' # deprecate?
_git_completion_targets[gmt]=_git_mergetool
alias gmtvim='command git mergetool --no-prompt --tool=vimdiff' # deprecate?
_git_completion_targets[gmtvim]=_git_mergetool
alias gmtl='command git mergetool --no-prompt'
_git_completion_targets[gmtl]=_git_mergetool
alias gmtlvim='command git mergetool --no-prompt --tool=vimdiff'
_git_completion_targets[gmtlvim]=_git_mergetool

alias ggpull='command git pull origin "$(git_current_branch)"'
_git_completion_targets[ggpull]=_git_pull
alias ggpur='ggu'
alias gl='command git pull'
_git_completion_targets[gl]=_git_pull
alias gluc='command git pull upstream "$(git_current_branch)"'
_git_completion_targets[gluc]=_git_pull
alias glum='command git pull upstream "$(git_main_branch)"'
_git_completion_targets[glum]=_git_pull
alias gpr='command git pull --rebase'
_git_completion_targets[gpr]=_git_pull
alias gup='command git pull --rebase'
_git_completion_targets[gup]=_git_pull
alias gupa='command git pull --rebase --autostash'
_git_completion_targets[gupa]=_git_pull
alias gupav='command git pull --rebase --autostash --verbose'
_git_completion_targets[gupav]=_git_pull
alias gupom='command git pull --rebase origin "$(git_main_branch)"'
_git_completion_targets[gupom]=_git_pull
alias gupomi='command git pull --rebase=interactive origin "$(git_main_branch)"'
_git_completion_targets[gupomi]=_git_pull
alias gupv='command git pull --rebase --verbose'
_git_completion_targets[gupv]=_git_pull
function ggl {
  if (($# != 0 && $# != 1)); then
    command git pull origin "$*"
  else
    local b=
    (($# == 0)) && b=$(git_current_branch)
    command git pull origin "${b:-$1}"
  fi
}
_git_completion_targets[ggl]=_git_pull
function ggu {
  local b=
  (($# != 1)) && b=$(git_current_branch)
  command git pull --rebase origin "${b:-$1}"
}
#compdef _git ggl=git-checkout
#compdef _git ggpull=git-checkout
#compdef _git ggpur=git-checkout
#compdef _git ggu=git-checkout
_git_completion_targets[ggu]=_git_pull

alias ggpush='command git push origin "$(git_current_branch)"'
_git_completion_targets[ggpush]=_git_push
alias gp='command git push'
_git_completion_targets[gp]=_git_push
alias gpd='command git push --dry-run'
_git_completion_targets[gpd]=_git_push
alias gpf!='command git push --force'
_git_completion_targets[gpf!]=_git_push
alias gpf='command git push --force-with-lease'
_git_completion_targets[gpf]=_git_push
alias gpoat='command git push origin --all && command git push origin --tags'
_git_completion_targets[gpoat]=_git_push
alias gpod='command git push origin --delete'
_git_completion_targets[gpod]=_git_push
alias gpsup='command git push --set-upstream origin "$(git_current_branch)"'
_git_completion_targets[gpsup]=_git_push
alias gpsupf='command git push --set-upstream origin "$(git_current_branch)" --force-with-lease'
_git_completion_targets[gpsupf]=_git_push
alias gpu='command git push upstream'
_git_completion_targets[gpu]=_git_push
alias gpv='command git push --verbose'
_git_completion_targets[gpv]=_git_push
#is-at-least 2.30 "$git_version" && alias gpf='git push --force-with-lease --force-if-includes'
#is-at-least 2.30 "$git_version" && alias gpsupf='git push --set-upstream origin "$(git_current_branch)" --force-with-lease --force-if-includes'
function ggf {
  (($# != 1)) && local b=$(git_current_branch)
  command git push --force origin "${b:=$1}"
}
_git_completion_targets[ggf]=_git_push
function ggfl {
  (($# != 1)) && local b=$(git_current_branch)
  command git push --force-with-lease origin "${b:=$1}"
}
_git_completion_targets[ggfl]=_git_push
function ggp {
  if (($# != 0 && $# != 1)); then
    command git push origin "$*"
  else
    (($# == 0)) && local b=$(git_current_branch)
    command git push origin "${b:=$1}"
  fi
}
_git_completion_targets[ggp]=_git_push
function ggpnp {
  if (($# == 0)); then
    ggl && ggp
  else
    ggl "$*" && ggp "$*"
  fi
}
_git_completion_targets[ggpnp]=_git_push
#compdef _git ggf=git-checkout
#compdef _git ggfl=git-checkout
#compdef _git ggp=git-checkout
#compdef _git ggpnp=git-checkout
#compdef _git ggpush=git-checkout
#compdef _git gpoat=git-push

alias grb='command git rebase'
_git_completion_targets[grb]=_git_rebase
alias grba='command git rebase --abort'
_git_completion_targets[grba]=_git_rebase
alias grbc='command git rebase --continue'
_git_completion_targets[grbc]=_git_rebase
alias grbi='command git rebase --interactive'
_git_completion_targets[grbi]=_git_rebase
alias grbo='command git rebase --onto'
_git_completion_targets[grbo]=_git_rebase
alias grbs='command git rebase --skip'
_git_completion_targets[grbs]=_git_rebase
alias grbd='command git rebase "$(git_develop_branch)"'
_git_completion_targets[grbd]=_git_rebase
alias grbm='command git rebase "$(git_main_branch)"'
_git_completion_targets[grbm]=_git_rebase
alias grbom='command git rebase "origin/$(git_main_branch)"'
_git_completion_targets[grbom]=_git_rebase

alias gr='command git remote'
_git_completion_targets[gr]=_git_remote
alias gra='command git remote add'
_git_completion_targets[gra]=_git_remote
alias grmv='command git remote rename'
_git_completion_targets[grmv]=_git_remote
alias grrm='command git remote remove'
_git_completion_targets[grrm]=_git_remote
alias grset='command git remote set-url'
_git_completion_targets[grset]=_git_remote
alias grup='command git remote update'
_git_completion_targets[grup]=_git_remote
alias grv='command git remote --verbose'
_git_completion_targets[grv]=_git_remote

alias gpristine='command git reset --hard && command git clean --force -dfx'
alias grh='command git reset'
_git_completion_targets[grh]=_git_reset
alias grhh='command git reset --hard'
_git_completion_targets[grhh]=_git_reset
alias grhk='command git reset --keep'
_git_completion_targets[grhk]=_git_reset
alias grhs='command git reset --soft'
_git_completion_targets[grhs]=_git_reset
alias groh='command git reset "origin/$(git_current_branch)" --hard'
_git_completion_targets[groh]=_git_reset
alias grt='cd "$(command git rev-parse --show-toplevel || echo .)"'
alias gru='command git reset --'
_git_completion_targets[gru]=_git_reset

alias grs='command git restore'
_git_completion_targets[grs]=_git_restore
alias grss='command git restore --source'
_git_completion_targets[grss]=_git_restore
alias grst='command git restore --staged'
_git_completion_targets[grst]=_git_restore

alias gunwip='command git rev-list --max-count=1 --format="%s" HEAD | grep -q "\--wip--" && command git reset HEAD~1'
alias grev='command git revert'
_git_completion_targets[grev]=_git_revert

alias grm='command git rm'
_git_completion_targets[grm]=_git_rm
alias grmc='command git rm --cached'
_git_completion_targets[grmc]=_git_rm

alias gcount='command git shortlog --summary --numbered'
_git_completion_targets[gcount]=_git_shortlog
#compdef _git gcount complete -F _git gcount

alias gsh='command git show'
_git_completion_targets[gsh]=_git_show
alias gsps='command git show --pretty=short --show-signature'
_git_completion_targets[gsps]=_git_show

alias gsta='command git stash save'
_git_completion_targets[gsta]=_git_stash
alias gstaa='command git stash apply'
_git_completion_targets[gstaa]=_git_stash
alias gstall='command git stash --all'
_git_completion_targets[gstall]=_git_stash
alias gstc='command git stash clear'
_git_completion_targets[gstc]=_git_stash
alias gstd='command git stash drop'
_git_completion_targets[gstd]=_git_stash
alias gstl='command git stash list'
_git_completion_targets[gstl]=_git_stash
alias gstp='command git stash pop'
_git_completion_targets[gstp]=_git_stash
alias gsts='command git stash show'
_git_completion_targets[gsts]=_git_stash
alias gstu='gsta --include-untracked'
_git_completion_targets[gstu]=_git_stash
#is-at-least 2.13 "$git_version" && alias gsta='command git stash push'

alias gsb='command git status --short --branch'
_git_completion_targets[gsb]=_git_status
alias gss='command git status --short'
_git_completion_targets[gss]=_git_status
alias gst='command git status'
_git_completion_targets[gst]=_git_status

alias gsi='command git submodule init'
_git_completion_targets[gsi]=_git_submodule
alias gsu='command git submodule update'
_git_completion_targets[gsu]=_git_submodule

alias git-svn-dcommit-push='command git svn dcommit && command git push github "$(git_main_branch):svntrunk"'
alias gsd='command git svn dcommit'
_git_completion_targets[gsd]=_git_svn
alias gsr='command git svn rebase'
_git_completion_targets[gsr]=_git_svn
#compdef _git git-svn-dcommit-push=git

alias gsw='command git switch'
_git_completion_targets[gsw]=_git_switch
alias gswc='command git switch --create'
_git_completion_targets[gswc]=_git_switch
alias gswd='command git switch "$(git_develop_branch)"'
_git_completion_targets[gswd]=_git_switch
alias gswm='command git switch "$(git_main_branch)"'
_git_completion_targets[gswm]=_git_switch

alias gta='command git tag --annotate'
_git_completion_targets[gta]=_git_tag
alias gts='command git tag --sign'
_git_completion_targets[gts]=_git_tag
alias gtv='command git tag | sort -V'
_git_completion_targets[gtv]=_git_tag
function gtl {
  command git tag --sort=-v:refname -n --list "$1*"
}
_git_completion_targets[gtl]=_git_tag
#compdef _git gtl=git-tag

alias gignore='command git update-index --assume-unchanged'
alias gunignore='command git update-index --no-assume-unchanged'

alias gwch='command git whatchanged -p --abbrev-commit --pretty=medium'
_git_completion_targets[gwch]=_git_whatchanged

alias gwt='command git worktree'
_git_completion_targets[gwt]=_git_worktree
alias gwta='command git worktree add'
_git_completion_targets[gwta]=_git_worktree
alias gwtls='command git worktree list'
_git_completion_targets[gwtls]=_git_worktree
alias gwtmv='command git worktree move'
_git_completion_targets[gwtmv]=_git_worktree
alias gwtrm='command git worktree remove'
_git_completion_targets[gwtrm]=_git_worktree

alias gk='\gitk --all --branches'
alias gke='\gitk --all $(git log --walk-reflogs --pretty=%h)'
# alias gk='\gitk --all --branches &!'
# alias gke='\gitk --all $(git log --walk-reflogs --pretty=%h) &!'
#compdef _git gk='command gitk'
#compdef _git gke='command gitk'

_git_completion_targets[git]=__git_main
_git_completion_targets[gitk]=__gitk_main

_git_load_completion() {
  local script
  for script in /opt/homebrew/etc/bash_completion.d/git-completion.bash \
                /Library/Developer/CommandLineTools/usr/share/git-core/git-completion.bash \
                /Applications/Xcode.app/Contents/Developer/usr/share/git-core/git-completion.bash; do
    [[ -r $script ]] && { source "$script"; break; }
  done
  declare -F __git_complete >/dev/null || return 1
  local name
  for name in "${!_git_completion_targets[@]}"; do
    __git_complete "$name" "${_git_completion_targets[$name]}"
  done
  return 124
}
complete -o bashdefault -o default -o nospace -F _git_load_completion "${!_git_completion_targets[@]}"
