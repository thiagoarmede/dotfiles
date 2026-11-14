#include <config.h>

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#include "builtins.h"
#include "shell.h"
#include "common.h"
#include "alias.h"
#include "sig.h"

#include <readline/readline.h>
#include <readline/history.h>

extern int _rl_last_c_pos;
extern int _rl_screenwidth;
extern int find_reserved_word(const char *);
extern char *find_user_command(const char *);
extern int executable_file(const char *);

#ifndef FASTLINE_BUILT_FOR_BASH
#error "build with make, which sets FASTLINE_BUILT_FOR_BASH"
#endif

#define SUGGESTION_COLOR "\033[90m"
#define VALID_COMMAND_COLOR "\033[32m"
#define INVALID_COMMAND_COLOR "\033[31m"
#define RESET_COLOR "\033[0m"
#define MAX_COMMAND_WORD 256
#define SKIP_STATES (RL_STATE_ISEARCH | RL_STATE_NSEARCH | RL_STATE_SEARCH | RL_STATE_NUMERICARG | RL_STATE_COMPLETING | RL_STATE_VIMOTION)

static rl_voidfunc_t *previous_redisplay;
static rl_hook_func_t *previous_signal_hook;
static int enabled;
static int suggestion_drawn;
static char *suggestion;
static size_t suggestion_capacity;

static char cached_word[MAX_COMMAND_WORD];
static int cached_word_valid;

static int display_width(const char *text, size_t nbytes)
{
  mbstate_t state;
  size_t offset = 0;
  int width = 0;

  memset(&state, 0, sizeof state);
  while (offset < nbytes)
    {
      wchar_t wc;
      size_t used = mbrtowc(&wc, text + offset, nbytes - offset, &state);
      if (used == (size_t)-1 || used == (size_t)-2)
        return -1;
      if (used == 0)
        used = 1;
      int char_width = wcwidth(wc);
      if (char_width < 0)
        return -1;
      width += char_width;
      offset += used;
    }
  return width;
}

static size_t prefix_fitting_width(const char *text, int max_width)
{
  mbstate_t state;
  size_t offset = 0;
  size_t length = strlen(text);
  int width = 0;

  memset(&state, 0, sizeof state);
  while (offset < length)
    {
      wchar_t wc;
      size_t used = mbrtowc(&wc, text + offset, length - offset, &state);
      if (used == (size_t)-1 || used == (size_t)-2 || used == 0)
        break;
      int char_width = wcwidth(wc);
      if (char_width < 0 || width + char_width > max_width)
        break;
      width += char_width;
      offset += used;
    }
  return offset;
}

static int has_control_chars(const char *text, size_t nbytes)
{
  for (size_t i = 0; i < nbytes; i++)
    {
      unsigned char c = (unsigned char)text[i];
      if (c < 0x20 || c == 0x7f)
        return 1;
    }
  return 0;
}

static void clear_suggestion(void)
{
  if (suggestion)
    suggestion[0] = '\0';
}

static int has_suggestion(void)
{
  return suggestion && suggestion[0] != '\0';
}

static void store_suggestion(const char *text)
{
  size_t length = strlen(text);
  if (length + 1 > suggestion_capacity)
    {
      suggestion_capacity = length + 64;
      suggestion = realloc(suggestion, suggestion_capacity);
    }
  memcpy(suggestion, text, length + 1);
}

static const char *find_history_suggestion(const char *line, int length)
{
  HIST_ENTRY **entries = history_list();
  if (!entries || length == 0)
    return NULL;
  for (int i = history_length - 1; i >= 0; i--)
    {
      const char *candidate = entries[i] ? entries[i]->line : NULL;
      if (!candidate || strncmp(candidate, line, length) != 0)
        continue;
      const char *rest = candidate + length;
      if (*rest == '\0' || strchr(rest, '\n'))
        continue;
      return rest;
    }
  return NULL;
}

static int is_word_delimiter(char c)
{
  return c == ' ' || c == '\t' || c == ';' || c == '|' || c == '&' || c == '<' || c == '>' || c == '(' || c == ')';
}

static int command_exists(const char *word)
{
  if (find_alias(word) || find_function(word) || find_shell_builtin((char *)word) || find_reserved_word(word) >= 0)
    return 1;
  if (absolute_program(word))
    return executable_file(word) || file_isdir(word);
  char *path = find_user_command(word);
  if (path)
    {
      free(path);
      return 1;
    }
  return 0;
}

static int cached_command_exists(const char *word)
{
  if (strcmp(word, cached_word) != 0)
    {
      strcpy(cached_word, word);
      cached_word_valid = command_exists(word);
    }
  return cached_word_valid;
}

static void move_cursor(FILE *out, int columns)
{
  if (columns > 0)
    fprintf(out, "\033[%dC", columns);
  else if (columns < 0)
    fprintf(out, "\033[%dD", -columns);
}

static void color_command_word(FILE *out, int line_start_column)
{
  int start = 0;
  while (start < rl_end && (rl_line_buffer[start] == ' ' || rl_line_buffer[start] == '\t'))
    start++;
  int end = start;
  while (end < rl_end && !is_word_delimiter(rl_line_buffer[end]))
    end++;
  int length = end - start;
  if (length == 0 || length >= MAX_COMMAND_WORD)
    return;

  char word[MAX_COMMAND_WORD];
  memcpy(word, rl_line_buffer + start, length);
  word[length] = '\0';
  if (strpbrk(word, "=$`'\"\\~*?["))
    return;

  int word_column = line_start_column + display_width(rl_line_buffer, start);
  int word_width = display_width(word, length);
  if (word_width < 0)
    return;

  move_cursor(out, word_column - _rl_last_c_pos);
  fputs(cached_command_exists(word) ? VALID_COMMAND_COLOR : INVALID_COMMAND_COLOR, out);
  fwrite(word, 1, length, out);
  fputs(RESET_COLOR, out);
  move_cursor(out, _rl_last_c_pos - (word_column + word_width));
}

static void draw_suggestion(FILE *out)
{
  clear_suggestion();
  const char *rest = find_history_suggestion(rl_line_buffer, rl_end);
  if (!rest)
    return;
  int available = _rl_screenwidth - _rl_last_c_pos - 1;
  if (available <= 0)
    return;
  size_t visible = prefix_fitting_width(rest, available);
  if (visible == 0 || has_control_chars(rest, visible))
    return;

  store_suggestion(rest);
  fputs(SUGGESTION_COLOR, out);
  fwrite(rest, 1, visible, out);
  fputs(RESET_COLOR, out);
  move_cursor(out, -display_width(rest, visible));
  suggestion_drawn = 1;
}

static void erase_suggestion(void)
{
  if (!suggestion_drawn)
    return;
  fputs("\033[K", rl_outstream);
  fflush(rl_outstream);
  suggestion_drawn = 0;
}

static int signal_hook(void)
{
  if (interrupt_state)
    {
      erase_suggestion();
      clear_suggestion();
    }
  return previous_signal_hook ? previous_signal_hook() : 0;
}

static void decorate_line(void)
{
  FILE *out = rl_outstream;
  clear_suggestion();
  if (RL_ISSTATE(SKIP_STATES) || rl_end == 0 || has_control_chars(rl_line_buffer, rl_end))
    return;

  int width_to_point = display_width(rl_line_buffer, rl_point);
  int total_width = display_width(rl_line_buffer, rl_end);
  if (width_to_point < 0 || total_width < 0)
    return;
  int line_start_column = _rl_last_c_pos - width_to_point;
  if (line_start_column < 0 || line_start_column + total_width >= _rl_screenwidth)
    return;

  color_command_word(out, line_start_column);
  if (rl_point == rl_end)
    draw_suggestion(out);
  fflush(out);
}

static void fastline_redisplay(void)
{
  if (rl_signal_event_hook != signal_hook)
    {
      previous_signal_hook = rl_signal_event_hook;
      rl_signal_event_hook = signal_hook;
    }
  erase_suggestion();
  rl_redisplay();
  decorate_line();
}

static int accept_suggestion_or(rl_command_func_t *fallback, int count, int key)
{
  if (has_suggestion() && rl_point == rl_end)
    {
      char *text = strdup(suggestion);
      erase_suggestion();
      rl_insert_text(text);
      free(text);
      return 0;
    }
  return fallback(count, key);
}

static int fastline_forward_char(int count, int key)
{
  return accept_suggestion_or(rl_forward_char, count, key);
}

static int fastline_end_of_line(int count, int key)
{
  return accept_suggestion_or(rl_end_of_line, count, key);
}

static int fastline_forward_word(int count, int key)
{
  if (!has_suggestion() || rl_point != rl_end)
    return rl_forward_word(count, key);
  size_t i = 0;
  while (suggestion[i] && !isalnum((unsigned char)suggestion[i]))
    i++;
  while (suggestion[i] && isalnum((unsigned char)suggestion[i]))
    i++;
  char *text = strndup(suggestion, i);
  erase_suggestion();
  rl_insert_text(text);
  free(text);
  return 0;
}

static int fastline_accept_line(int count, int key)
{
  erase_suggestion();
  clear_suggestion();
  return rl_newline(count, key);
}

static int fastline_complete(int count, int key)
{
  erase_suggestion();
  clear_suggestion();
  return rl_complete(count, key);
}

static void enable_hooks(void)
{
  if (enabled)
    return;
  previous_redisplay = rl_redisplay_function;
  rl_redisplay_function = fastline_redisplay;
  enabled = 1;
}

static void disable_hooks(void)
{
  if (!enabled)
    return;
  erase_suggestion();
  rl_redisplay_function = previous_redisplay ? previous_redisplay : rl_redisplay;
  if (rl_signal_event_hook == signal_hook)
    rl_signal_event_hook = previous_signal_hook;
  enabled = 0;
}

int fastline_builtin(WORD_LIST *list)
{
  if (!list)
    {
      printf("fastline: %s\n", enabled ? "on" : "off");
      return EXECUTION_SUCCESS;
    }
  if (strcmp(list->word->word, "on") == 0)
    enable_hooks();
  else if (strcmp(list->word->word, "off") == 0)
    disable_hooks();
  else
    {
      builtin_usage();
      return EX_USAGE;
    }
  return EXECUTION_SUCCESS;
}

static int built_for_running_shell(void)
{
  const char *running = shell_version_string();
  if (strcmp(running, FASTLINE_BUILT_FOR_BASH) == 0 && rl_readline_version == RL_READLINE_VERSION)
    return 1;
  fprintf(stderr, "fastline: built for bash %s with readline %d.%d, but this is bash %s with readline %s; rebuild it with: dot build\n",
          FASTLINE_BUILT_FOR_BASH, RL_VERSION_MAJOR, RL_VERSION_MINOR, running, rl_library_version);
  return 0;
}

int fastline_builtin_load(char *name)
{
  if (!built_for_running_shell())
    return 0;
  rl_add_defun("fastline-forward-char", fastline_forward_char, -1);
  rl_add_defun("fastline-end-of-line", fastline_end_of_line, -1);
  rl_add_defun("fastline-forward-word", fastline_forward_word, -1);
  rl_add_defun("fastline-accept-line", fastline_accept_line, -1);
  rl_add_defun("fastline-complete", fastline_complete, -1);
  enable_hooks();
  return 1;
}

void fastline_builtin_unload(char *name)
{
  disable_hooks();
  free(suggestion);
  suggestion = NULL;
  suggestion_capacity = 0;
}

char *fastline_doc[] = {
  "Inline history suggestions and command highlighting for readline.",
  "",
  "With no argument, print whether fastline is active. `on` and `off`",
  "toggle it. Loading the builtin turns it on and registers the readline",
  "functions fastline-forward-char, fastline-end-of-line,",
  "fastline-forward-word (accept all or part of the suggestion, otherwise",
  "behave like the standard command), fastline-accept-line and",
  "fastline-complete (clear the suggestion, then accept or complete).",
  NULL
};

struct builtin fastline_struct = {
  "fastline",
  fastline_builtin,
  BUILTIN_ENABLED,
  fastline_doc,
  "fastline [on|off]",
  0
};
