# Terminal output for dot: a header, one line per step with a spinner while it runs and
# a check mark when it finishes, and detail lines under a step.
#
# ui_step <title> <command...>   Run a command with its output hidden; on failure, show
#                                its last lines. Inside the command, step_title sets the
#                                line shown when it finishes and step_note adds a detail
#                                line ("+ text", "- text", "~ text", or ". text").
# ui_ask <title>                 Announce a step that needs the user's input.
# Plain output without colors or spinner when stdout is not a terminal.

if [[ -t 1 ]]; then
  UI_TTY=1
  C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_DIM=$'\033[2m'
  C_GREEN=$'\033[32m' C_RED=$'\033[31m' C_YELLOW=$'\033[33m' C_CYAN=$'\033[36m'
else
  UI_TTY=0
  C_RESET='' C_BOLD='' C_DIM='' C_GREEN='' C_RED='' C_YELLOW='' C_CYAN=''
fi
SECONDS=$(($(date +%s) - ${DOT_STARTED_AT:-$(date +%s)}))
UI_SPINNER=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
UI_WORK=$(mktemp -d)
STEP_LOG=$UI_WORK/log
export STEP_TITLE_FILE=$UI_WORK/title STEP_NOTES_FILE=$UI_WORK/notes

ui_cleanup() {
  ((UI_TTY)) && printf '\033[?25h'
  rm -rf "$UI_WORK"
}
trap ui_cleanup EXIT
trap 'exit 130' INT TERM

ui_header() { printf '\n  %s%s%s  %s%s%s\n\n' "$C_BOLD" "$1" "$C_RESET" "$C_DIM" "$2" "$C_RESET"; }
ui_ok() { printf '  %s✓%s %s\n' "$C_GREEN" "$C_RESET" "$1"; }
ui_fail() { printf '  %s✗%s %s\n' "$C_RED" "$C_RESET" "$1"; }
ui_ask() { printf '  %s›%s %s\n' "$C_CYAN" "$C_RESET" "$1"; }
ui_line() { printf '      %s\n' "$1"; }

ui_detail() {
  local sign=${1%% *} text=${1#* } color=$C_DIM
  case $sign in
    +) color=$C_GREEN ;;
    -) color=$C_RED ;;
    '~') color=$C_YELLOW ;;
    .) sign='·' ;;
  esac
  printf '      %s%s%s %s\n' "$color" "$sign" "$C_RESET" "$text"
}

ui_details() {
  local line
  while IFS= read -r line; do
    if [[ -n $line ]]; then ui_detail "$line"; fi
  done
}

ui_done() {
  local elapsed=$SECONDS duration
  if ((elapsed >= 60)); then duration="$((elapsed / 60))m $((elapsed % 60))s"; else duration="${elapsed}s"; fi
  printf '\n  %sDone in %s.%s %s\n\n' "$C_BOLD" "$duration" "$C_RESET" "${1-}"
}

step_title() { printf '%s' "$1" >"$STEP_TITLE_FILE"; }
step_note() { printf '%s\n' "$1" >>"$STEP_NOTES_FILE"; }

ui_last_log_line() {
  tail -n 1 "$STEP_LOG" | sed $'s/\033\\[[0-9;]*[A-Za-z]//g' | LC_ALL=C tr -cd '\40-\176'
}

ui_spin_while() {
  local pid=$1 title=$2 frame=0 width
  width=$(($(tput cols 2>/dev/null || echo 80) - ${#title} - 8))
  ((width < 0)) && width=0
  printf '\033[?25l'
  while kill -0 "$pid" 2>/dev/null; do
    printf '\r\033[K  %s%s%s %s  %s%.*s%s' "$C_CYAN" "${UI_SPINNER[frame % 10]}" "$C_RESET" "$title" "$C_DIM" "$width" "$(ui_last_log_line)" "$C_RESET"
    frame=$((frame + 1))
    sleep 0.08
  done
  printf '\r\033[K\033[?25h'
}

ui_step() {
  local title=$1 status=0
  shift
  : >"$STEP_LOG"
  : >"$STEP_NOTES_FILE"
  rm -f "$STEP_TITLE_FILE"
  ("$@") >"$STEP_LOG" 2>&1 </dev/null &
  local pid=$!
  ((UI_TTY)) && ui_spin_while "$pid" "$title"
  wait "$pid" || status=$?
  [[ -s $STEP_TITLE_FILE ]] && title=$(cat "$STEP_TITLE_FILE")
  if ((status == 0)); then
    ui_ok "$title"
    ui_details <"$STEP_NOTES_FILE"
  else
    ui_fail "$title"
    tail -n 15 "$STEP_LOG" | while IFS= read -r line; do ui_line "$line"; done
  fi
  return "$status"
}
