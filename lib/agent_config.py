"""Sync agent settings that live in files the agents rewrite themselves.

Usage: agent_config.py codex-capture | codex-restore | mcp-capture | mcp-restore

codex-*: ~/.codex/config.toml <-> codex/config.toml. Tables and keys that only make
sense on one machine (trusted projects, local marketplaces, microphone id) stay local.

mcp-*: Claude Code's user-scoped MCP servers <-> claude/mcp-servers.json. Every env
and header value is stored in the repo as a ${DOT_...} placeholder; the real value
lives in ~/.config/dotfiles/secrets.env, which is never committed. Capturing merges
into the repo (a server missing on this machine is not deleted); restoring adds the
servers this machine lacks and asks for secrets it does not have yet.
"""

import getpass
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
HOME = Path.home()

CODEX_LOCAL = HOME / ".codex" / "config.toml"
CODEX_REPO = REPO / "codex" / "config.toml"
MACHINE_TABLES = re.compile(r"^\[(projects|marketplaces)[.\]]")
MACHINE_KEYS = {"microphoneInputDeviceId"}

CLAUDE_STATE = HOME / ".claude.json"
MCP_REPO = REPO / "claude" / "mcp-servers.json"
SECRETS = HOME / ".config" / "dotfiles" / "secrets.env"
SECRET_FIELDS = ("env", "headers")
PLACEHOLDER = re.compile(r"^\$\{([A-Z0-9_]+)\}$")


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
    if write_if_changed(CODEX_REPO, join_tables(shared)):
        print("captured ~/.codex/config.toml")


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
        print("updated ~/.codex/config.toml")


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
    if write_if_changed(MCP_REPO, json.dumps(servers, indent=2, sort_keys=True) + "\n"):
        print("captured MCP servers")


def resolve(name, config, secrets):
    for field in SECRET_FIELDS:
        for key, value in (config.get(field) or {}).items():
            match = PLACEHOLDER.match(value) if isinstance(value, str) else None
            if not match:
                continue
            variable = match.group(1)
            if not secrets.get(variable) and sys.stdin.isatty():
                secrets[variable] = getpass.getpass(
                    f"MCP server '{name}' needs {field} {key} ({variable}); paste it or press Enter to skip: "
                )
            if not secrets.get(variable):
                print(f"skipped MCP server '{name}': set {variable} in {SECRETS}")
                return None
            config[field][key] = secrets[variable]
    return config


def mcp_restore():
    present = local_servers()
    missing = {name: config for name, config in repo_servers().items() if name not in present}
    if not missing:
        return
    claude = shutil.which("claude") or str(HOME / ".local" / "bin" / "claude")
    if not os.access(claude, os.X_OK):
        print("skipped MCP servers: the claude command is not installed")
        return
    secrets = read_secrets()
    for name, config in sorted(missing.items()):
        config = resolve(name, config, secrets)
        if config is None:
            continue
        subprocess.run([claude, "mcp", "add-json", "-s", "user", name, json.dumps(config)], check=True)
    write_secrets(secrets)


COMMANDS = {
    "codex-capture": codex_capture,
    "codex-restore": codex_restore,
    "mcp-capture": mcp_capture,
    "mcp-restore": mcp_restore,
}

if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in COMMANDS:
        sys.exit(__doc__)
    COMMANDS[sys.argv[1]]()
