#!/usr/bin/env python3
"""Prints the installed Steam games as JSON: [{id, name, minutes, last}], last played first."""
import json
import re
import sys
from pathlib import Path

ROOT = Path.home() / ".local/share/Steam"
TOOLS = re.compile(r"^(Proton |Steam Linux Runtime|Steamworks Common)|Dedicated Server$")
TOKEN = re.compile(r'"((?:\\.|[^"\\])*)"|([{}])')


def read(path):
    """Valve's text format as nested dicts with keys in small letters."""
    top = {}
    stack = [top]
    key = None
    for match in TOKEN.finditer(path.read_text(encoding="utf-8", errors="replace")):
        if match[2] == "{":
            inner = {}
            stack[-1][key] = inner
            stack.append(inner)
            key = None
        elif match[2] == "}":
            if len(stack) > 1:
                stack.pop()
            key = None
        elif key is None:
            key = match[1].lower()
        else:
            stack[-1][key] = re.sub(r"\\(.)", r"\1", match[1])
            key = None
    return top


def dig(tree, *names):
    for name in names:
        tree = tree.get(name, {}) if isinstance(tree, dict) else {}
    return tree if isinstance(tree, dict) else {}


def played():
    """Minutes and last time per game, of the account used last."""
    users = dig(read(ROOT / "config/loginusers.vdf"), "users")
    recent = [i for i, u in users.items() if isinstance(u, dict) and u.get("mostrecent") == "1"] or list(users)
    if not recent:
        return {}
    account = int(recent[0]) - 76561197960265728
    config = read(ROOT / f"userdata/{account}/config/localconfig.vdf")
    return dig(config, "userlocalconfigstore", "software", "valve", "steam", "apps")


def main():
    try:
        folders = dig(read(ROOT / "steamapps/libraryfolders.vdf"), "libraryfolders")
        paths = {Path(f["path"]) for f in folders.values() if isinstance(f, dict) and "path" in f}
    except OSError:
        print("[]")
        return
    try:
        history = played()
    except (OSError, ValueError):
        history = {}
    games = {}
    for path in paths:
        for manifest in (path / "steamapps").glob("appmanifest_*.acf"):
            try:
                app = dig(read(manifest), "appstate")
                number, name = app["appid"], app["name"]
                ready = int(app.get("stateflags", "0")) & 4
            except (OSError, KeyError, ValueError):
                continue
            if not ready or not number.isdigit() or TOOLS.search(name):
                continue
            seen = dig(history, number)
            games[number] = {
                "id": number,
                "name": name,
                "minutes": int(seen.get("playtime", "0")),
                "last": int(seen.get("lastplayed", "0")),
            }
    json.dump(sorted(games.values(), key=lambda g: (-g["last"], g["name"].lower())), sys.stdout)


main()
