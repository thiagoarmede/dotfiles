"""Sync agent settings that live in files the agents rewrite themselves.

Usage: agent_config.py codex-capture | codex-restore | mcp-capture | mcp-restore

codex-*: ~/.codex/config.toml <-> codex/config.toml. Tables and keys that only make
sense on one machine (trusted projects, local marketplaces, microphone id) stay local.

mcp-*: Claude Code's user-scoped MCP servers <-> claude/mcp-servers.json. Every env
and header value is stored in the repo as a ${DOT_...} placeholder; the real value
lives in ~/.config/dotfiles/secrets.env, which is never committed. Capturing merges
into the repo (a server missing on this machine is not deleted); restoring adds the
servers this machine lacks, skipping any whose secrets are not set yet.
t3-*: the T3 Code theme choice in ~/.t3/userdata/settings.json <-> t3/settings.json.
The rest of that file stays local. The themes themselves are a tracked folder.

mcp-missing: print "VARIABLE<TAB>server<TAB>what" for each secret mcp-restore lacks.
secret-set VARIABLE: store the value read from stdin in the secrets file.

Results go to the file named by $STEP_NOTES_FILE when set (see lib/ui.bash), else stdout.
"""

import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
HOME = Path.home()

CODEX_LOCAL = HOME / ".codex" / "config.toml"
CODEX_REPO = REPO / "codex" / "config.toml"
MACHINE_TABLES = re.compile(r"^\[(projects|marketplaces)[.\]]")
MACHINE_KEYS = {"microphoneInputDeviceId"}

T3_LOCAL = HOME / ".t3" / "userdata" / "settings.json"
T3_REPO = REPO / "t3" / "settings.json"
T3_THEMES = HOME / ".t3" / "userdata" / "themes"
T3_SHARED_KEYS = ("defaultTheme",)

CLAUDE_STATE = HOME / ".claude.json"
MCP_REPO = REPO / "claude" / "mcp-servers.json"
SECRETS = HOME / ".config" / "dotfiles" / "secrets.env"
SECRET_FIELDS = ("env", "headers")
PLACEHOLDER = re.compile(r"^\$\{([A-Z0-9_]+)\}$")


def note(line):
    notes = os.environ.get("STEP_NOTES_FILE")
    if notes:
        with open(notes, "a") as file:
            file.write(line + "\n")
    else:
        print(line)


def write_if_changed(path, text, mode=None):
    if path.exists() and path.read_text() == text:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    if mode is not None:
        path.chmod(mode)
    return True


def toml_tables(text):
    tables = [(None, [])]
    for line in text.splitlines():
        if line.lstrip().startswith("["):
            tables.append((line.strip(), []))
        tables[-1][1].append(line)
    return tables


def key_of(line):
    match = re.match(r"\s*([A-Za-z0-9_\-\"']+)\s*=", line)
    return match.group(1).strip("\"'") if match else None


def is_machine_table(header):
    return header is not None and bool(MACHINE_TABLES.match(header))


def join_tables(tables):
    blocks = ["\n".join(lines).strip("\n") for _, lines in tables]
    return "\n\n".join(block for block in blocks if block) + "\n"


def codex_capture():
    if not CODEX_LOCAL.exists():
        return
    shared = [
        (header, [line for line in lines if key_of(line) not in MACHINE_KEYS])
        for header, lines in toml_tables(CODEX_LOCAL.read_text())
        if not is_machine_table(header)
    ]
    write_if_changed(CODEX_REPO, join_tables(shared))


def codex_restore():
    if not CODEX_REPO.exists():
        return
    local = toml_tables(CODEX_LOCAL.read_text()) if CODEX_LOCAL.exists() else []
    local_keys = {}
    for header, lines in local:
        for line in lines:
            if key_of(line) in MACHINE_KEYS:
                local_keys.setdefault(header, []).append(line)
    merged = []
    for header, lines in toml_tables(CODEX_REPO.read_text()):
        merged.append((header, lines + local_keys.pop(header, [])))
    merged.extend((header, [header] + lines) for header, lines in local_keys.items() if header)
    merged.extend((header, lines) for header, lines in local if is_machine_table(header))
    if write_if_changed(CODEX_LOCAL, join_tables(merged), mode=0o600):
        note("~ Updated Codex settings")


def read_json(path):
    return json.loads(path.read_text()) if path.exists() else {}


def theme_name(theme_id):
    theme = T3_THEMES / f"{theme_id}.json"
    return read_json(theme).get("name", theme_id) if theme.exists() else theme_id


def t3_capture():
    local = read_json(T3_LOCAL)
    shared = {key: local[key] for key in T3_SHARED_KEYS if key in local}
    if shared:
        write_if_changed(T3_REPO, json.dumps(shared, indent=2, sort_keys=True) + "\n")


def t3_restore():
    shared = read_json(T3_REPO)
    local = read_json(T3_LOCAL)
    changes = {key: value for key, value in shared.items() if local.get(key) != value}
    if not changes:
        return
    local.update(changes)
    if "defaultTheme" in changes:
        local["defaultThemeSetAt"] = datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")
        note(f"~ Switched to {theme_name(changes['defaultTheme'])}")
    write_if_changed(T3_LOCAL, json.dumps(local, indent=2) + "\n")


def read_secrets():
    secrets = {}
    if SECRETS.exists():
        for line in SECRETS.read_text().splitlines():
            if "=" in line and not line.lstrip().startswith("#"):
                name, value = line.split("=", 1)
                parsed = shlex.split(value)
                secrets[name.strip()] = parsed[0] if parsed else ""
    return secrets


def write_secrets(secrets):
    text = "".join(f"{name}={shlex.quote(value)}\n" for name, value in sorted(secrets.items()))
    write_if_changed(SECRETS, text, mode=0o600)


def placeholder_name(server, key):
    return "DOT_" + re.sub(r"[^A-Z0-9]+", "_", f"{server}_{key}".upper()).strip("_")


def local_servers():
    if not CLAUDE_STATE.exists():
        return {}
    return json.loads(CLAUDE_STATE.read_text()).get("mcpServers", {})


def repo_servers():
    return json.loads(MCP_REPO.read_text()) if MCP_REPO.exists() else {}


def mcp_capture():
    secrets = read_secrets()
    servers = repo_servers()
    for name, config in local_servers().items():
        config = json.loads(json.dumps(config))
        for field in SECRET_FIELDS:
            for key, value in (config.get(field) or {}).items():
                if isinstance(value, str) and value and not PLACEHOLDER.match(value):
                    variable = placeholder_name(name, key)
                    secrets[variable] = value
                    config[field][key] = "${%s}" % variable
        servers[name] = config
    write_secrets(secrets)
    write_if_changed(MCP_REPO, json.dumps(servers, indent=2, sort_keys=True) + "\n")


def placeholders(config):
    for field in SECRET_FIELDS:
        for key, value in (config.get(field) or {}).items():
            match = PLACEHOLDER.match(value) if isinstance(value, str) else None
            if match:
                yield field, key, match.group(1)


def missing_servers():
    present = local_servers()
    return {name: config for name, config in sorted(repo_servers().items()) if name not in present}


def mcp_missing():
    secrets = read_secrets()
    for name, config in missing_servers().items():
        for field, key, variable in placeholders(config):
            if not secrets.get(variable):
                print(f"{variable}\t{name}\t{key} {field[:-1] if field == 'headers' else 'variable'}")


def secret_set(variable):
    secrets = read_secrets()
    secrets[variable] = sys.stdin.read().strip()
    write_secrets(secrets)


def mcp_restore():
    missing = missing_servers()
    if not missing:
        return
    claude = shutil.which("claude") or str(HOME / ".local" / "bin" / "claude")
    if not os.access(claude, os.X_OK):
        note(". Skipped MCP servers: Claude Code is not installed")
        return
    secrets = read_secrets()
    for name, config in missing.items():
        unset = [variable for _, _, variable in placeholders(config) if not secrets.get(variable)]
        if unset:
            note(f". Skipped MCP server {name}: no token yet (run 'dot install' again to add it)")
            continue
        for field, key, variable in placeholders(config):
            config[field][key] = secrets[variable]
        subprocess.run(
            [claude, "mcp", "add-json", "-s", "user", name, json.dumps(config)],
            check=True,
            stdout=subprocess.DEVNULL,
        )
        note(f"+ Added MCP server {name}")


COMMANDS = {
    "codex-capture": codex_capture,
    "codex-restore": codex_restore,
    "mcp-capture": mcp_capture,
    "mcp-restore": mcp_restore,
    "mcp-missing": mcp_missing,
    "t3-capture": t3_capture,
    "t3-restore": t3_restore,
}

if __name__ == "__main__":
    if sys.argv[1:2] == ["secret-set"] and len(sys.argv) == 3:
        secret_set(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] in COMMANDS:
        COMMANDS[sys.argv[1]]()
    else:
        sys.exit(__doc__)
