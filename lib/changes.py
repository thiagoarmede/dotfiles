"""Describe changes in the dotfiles repo as short lines a person can scan.

Usage: changes.py staged | worktree | range <from> <to>

staged compares the index with HEAD, worktree compares the working tree with HEAD,
and range compares two commits. Prints one line per changed item, starting with
"+ " (added), "- " (removed), or "~ " (updated).
"""

import json
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent

NAMED_FILES = {
    "home/.claude/CLAUDE.md": "Claude instructions (CLAUDE.md)",
    "home/.claude/settings.json": "Claude settings",
    "home/.codex/AGENTS.md": "Codex instructions (AGENTS.md)",
    "codex/config.toml": "Codex settings",
    "home/Library/Application Support/com.mitchellh.ghostty/config": "Ghostty settings",
    "t3/settings.json": "T3 Code theme choice",
}
IGNORED_FILES = {"home/.agents/.skill-lock.json"}
SKILL_PATH = re.compile(r"^home/\.(?:agents|claude|codex)/skills/([^/]+)")
BREW_ENTRY = re.compile(r'^(tap|brew|cask|npm|mas|vscode|go|cargo|uv)\s+"([^"]+)"')
BREW_KINDS = {
    "tap": "Homebrew tap",
    "brew": "package",
    "cask": "app",
    "npm": "npm package",
    "mas": "App Store app",
    "vscode": "VS Code extension",
    "go": "Go package",
    "cargo": "Cargo package",
    "uv": "uv tool",
}
VERBS = {"A": "+ Added", "D": "- Removed", "M": "~ Updated"}


def git(*args):
    return subprocess.run(["git", "-C", str(REPO), *args], capture_output=True, text=True).stdout


def label(path):
    if path in NAMED_FILES:
        return NAMED_FILES[path]
    skill = SKILL_PATH.match(path)
    if skill:
        return f"skill {skill.group(1)}"
    if path.startswith("home/.t3/userdata/themes/"):
        return f"T3 Code theme {theme_name(path)}"
    if path.startswith("home/.claude/output-styles/"):
        return f"Claude output style {Path(path).stem}"
    if path.startswith("home/.config/bash/fastline/"):
        return "fastline"
    if path.startswith("home/.config/bash/"):
        return f"shell {Path(path).stem} ({Path(path).name})"
    if path.startswith("home/"):
        return "~/" + path[len("home/"):]
    if path.startswith(("bin/", "lib/")):
        return "dot command"
    return path


def theme_name(path):
    file = REPO / path
    try:
        return json.loads(file.read_text())["name"]
    except (OSError, ValueError, KeyError):
        return Path(path).stem


class Comparison:
    def __init__(self, mode, args):
        self.mode = mode
        self.args = args

    def changed_files(self):
        if self.mode == "worktree":
            entries = git("status", "--porcelain", "-z", "-uall", "--no-renames").split("\0")
            for entry in filter(None, entries):
                code, path = entry[:2], entry[3:]
                yield ("A" if code == "??" or "A" in code else "D" if "D" in code else "M"), path
            return
        extra = ["--cached"] if self.mode == "staged" else self.args
        fields = git("diff", "--name-status", "--no-renames", "-z", *extra).split("\0")
        for status, path in zip(fields[::2], fields[1::2]):
            if status:
                yield status[0], path

    def old(self, path):
        base = self.args[0] if self.mode == "range" else "HEAD"
        return git("show", f"{base}:{path}")

    def new(self, path):
        if self.mode == "range":
            return git("show", f"{self.args[1]}:{path}")
        if self.mode == "staged":
            return git("show", f":{path}")
        file = REPO / path
        return file.read_text() if file.exists() else ""


def set_changes(old_items, new_items, describe):
    for item in sorted(new_items - old_items):
        yield "+ " + describe("Added", item)
    for item in sorted(old_items - new_items):
        yield "- " + describe("Removed", item)


def brewfile_lines(comparison, path):
    def entries(text):
        return {match.groups() for match in map(BREW_ENTRY.match, text.splitlines()) if match}

    return set_changes(
        entries(comparison.old(path)),
        entries(comparison.new(path)),
        lambda verb, entry: f"{verb} {BREW_KINDS[entry[0]]} {entry[1]}",
    )


def tracked_paths_lines(comparison, path):
    def paths(text):
        return {line for line in text.splitlines() if line.strip()}

    old, new = paths(comparison.old(path)), paths(comparison.new(path))
    for item in sorted(new - old):
        yield f"+ Now syncing ~/{item}"
    for item in sorted(old - new):
        yield f"- Stopped syncing ~/{item}"


def mcp_lines(comparison, path):
    def servers(text):
        return json.loads(text) if text.strip() else {}

    old, new = servers(comparison.old(path)), servers(comparison.new(path))
    yield from set_changes(set(old), set(new), lambda verb, name: f"{verb} MCP server {name}")
    for name in sorted(set(old) & set(new)):
        if old[name] != new[name]:
            yield f"~ Updated MCP server {name}"


CONTENT_DESCRIBERS = {
    "Brewfile": brewfile_lines,
    "tracked-paths": tracked_paths_lines,
    "claude/mcp-servers.json": mcp_lines,
}


def describe(comparison):
    lines = []
    statuses = {}
    for status, path in comparison.changed_files():
        if path in IGNORED_FILES:
            continue
        if path in CONTENT_DESCRIBERS:
            lines.extend(CONTENT_DESCRIBERS[path](comparison, path))
            continue
        statuses.setdefault(label(path), set()).add(status)
    for name, seen in statuses.items():
        verb = VERBS[seen.pop()] if len(seen) == 1 and seen <= {"A", "D"} else VERBS["M"]
        lines.append(f"{verb} {name}")
    return lines


if __name__ == "__main__":
    mode, args = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else ("", [])
    if mode not in ("staged", "worktree", "range") or (mode == "range") != (len(args) == 2):
        sys.exit(__doc__)
    for line in describe(Comparison(mode, args)):
        print(line)
