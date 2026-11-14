---
name: dotfiles
description: Sync, inspect, or extend the user's dotfiles repo, which holds their bash setup, Claude Code and Codex settings, T3 Code themes, agent instructions, skills, and MCP servers. Use when the user asks to save, sync, back up, update, or restore their dotfiles or agent configuration, set up a new machine, or start syncing another config file.
---

# Dotfiles

The `dot` command manages the repo. `dot path` prints where it lives.

| User asks to | Run |
|---|---|
| save, sync, back up, update the repo, pull changes from another machine | `dot sync` |
| set up this machine | `dot install` |
| see what changed or what is not synced | `dot status` |
| start syncing another file or folder under `$HOME` | `dot track <path>`, then `dot sync` |
| fix "fastline: built for bash …" after a Homebrew upgrade | `dot build` |

`dot sync` captures local changes, commits them, pulls other machines' changes, applies them here, and pushes. Pass a commit subject as the argument when the user describes the change, for example `dot sync "Add kubectl aliases"`.

Most tracked files under `$HOME` are symlinks into the repo, so editing `~/.bashrc`, `~/.claude/CLAUDE.md`, a skill, and so on already edits the repo. Codex's `config.toml` and Claude Code's MCP servers are copied instead, because their tools rewrite those files.

Never commit secrets. MCP server env and header values are stored as `${DOT_...}` placeholders; the real values live in `~/.config/dotfiles/secrets.env`, which stays on each machine. Machine-specific shell settings go in `~/.bash_profile.local`. `dot sync` refuses to commit files that look like they contain tokens; when it does, move the value to one of those files instead of weakening the check.

To stop syncing something, remove its line from `tracked-paths` (or delete the skill from the repo) and replace the symlink in `$HOME` with a real copy.

Report what `dot sync` committed and pulled. If the pull hits a conflict, resolve it in the repo, then run `dot sync` again.
