#!/usr/bin/env python3
"""Search the files of all connected cloud accounts by name.

cloud-search.py update   Brings the lists of names up to date, when it is time for that
cloud-search.py serve    Reads one search per line, and answers each with a line of JSON:
                         {"question", "found": [{"name", "folder", "account", "path", "dir"}]}

The lists are in ~/.cache/desktop-cloud, one per account, so that searching needs no
network. Only names, folders and dates are kept. OneDrive tells what changed since the
last time, so its list is refreshed often. Other accounts are listed again as a whole.
"""
import fcntl
import heapq
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

sys.dont_write_bytecode = True  # this folder is in the repo
import cloud  # noqa: E402

LISTS = Path.home() / ".cache/desktop-cloud"
GRAPH = "https://graph.microsoft.com/v1.0"
CHANGES_AFTER = 5 * 60      # seconds between asking what changed
WHOLE_AFTER = 6 * 60 * 60   # seconds between listing a whole account
MOST = 40                   # results
SHARED = 2                  # a folder of someone else
FORM = 2                    # of what is kept for OneDrive; another number starts again
CLUTTER = re.compile(r"(^|/)(node_modules|\.git|\.venv|site-packages|__pycache__|\.Trash-\d+|\.fuse_hidden[^/]*)(/|$)")


# Making the lists

def save(path, text):
    part = path.with_name(path.name + ".part")
    part.write_text(text)
    part.replace(path)


def save_list(name, entries):
    """One line per file: date, d or f, path"""
    save(LISTS / f"{name}.list", "".join(
        f"{when}\t{'d' if folder else 'f'}\t{path}\n" for path, folder, when in entries
        if not CLUTTER.search(path) and "\n" not in path))


def config_of(name):
    return json.loads(cloud.rclone("config", "dump"))[name]


def access(name):
    """A token that is still valid; rclone renews it when it is used"""
    def token():
        return json.loads(config_of(name)["token"])

    def left(found):
        return datetime.fromisoformat(re.sub(r"\.\d+", "", found["expiry"])).timestamp() - time.time()

    found = token()
    if left(found) < 300:
        cloud.rclone("about", f"{name}:", "--json")
        found = token()
    return found["access_token"]


def changes(name, drive):
    """OneDrive: everything the first time, and then only what changed"""
    store = LISTS / f"{name}.json"
    try:
        known = json.loads(store.read_text())
        if known["drive"] != drive or known["form"] != FORM:
            raise ValueError
    except (OSError, ValueError, KeyError):
        known = {"link": "", "items": {}}
    first = f"{GRAPH}/drives/{drive}/root/delta?$top=1000&$select=id,name,parentReference,folder,package,remoteItem,deleted,root,lastModifiedDateTime"
    items, link = known["items"], known["link"] or first
    headers = {"Authorization": "Bearer " + access(name)}
    changed, saved = known.get("changed", False), time.monotonic()
    while True:
        # The key goes only to Microsoft
        if not link.startswith(GRAPH + "/"):
            raise RuntimeError("Unexpected address in the list of changes")
        try:
            with urllib.request.urlopen(urllib.request.Request(link, headers=headers), timeout=60) as answer:
                page = json.load(answer)
        except urllib.error.HTTPError as error:
            if error.code == 410 and link != first:  # it no longer knows what we had
                items, link = {}, first
                continue
            if error.code in (429, 503):
                time.sleep(min(int(error.headers.get("Retry-After") or 10), 120))
                continue
            raise RuntimeError(f"Microsoft answered {error.code}") from None
        except OSError:
            raise RuntimeError("Microsoft cannot be reached") from None
        for item in page["value"]:
            changed = True
            if "deleted" in item or "package" in item:  # a OneNote notebook is not a file
                items.pop(item["id"], None)
            else:
                parent = "" if "root" in item else item.get("parentReference", {}).get("id", "")
                items[item["id"]] = [parent, item.get("name", ""),
                                     SHARED if "folder" in item.get("remoteItem", {}) else "folder" in item, item.get("lastModifiedDateTime", "")]
        if "@odata.nextLink" not in page:
            break
        link = page["@odata.nextLink"]
        if time.monotonic() - saved > 20:  # the first time takes minutes; go on from here when it is cut off
            save(store, json.dumps(known | {"form": FORM, "drive": drive, "link": link, "items": items, "changed": True}))
            saved = time.monotonic()
    shared, asked = known.get("shared", {}), known.get("asked", 0)
    if time.time() - asked > WHOLE_AFTER:
        changed, asked = True, time.time()
    if changed or not (LISTS / f"{name}.list").exists():
        paths = {}

        def path_of(key):
            """None when a folder above it is gone"""
            if key not in paths:
                paths[key] = None  # also ends a circle
                if key in items:
                    parent, title = items[key][:2]
                    above = "" if parent == "" else path_of(parent)
                    paths[key] = "" if parent == "" else None if above is None else f"{above}/{title}".lstrip("/")
            return paths[key]

        for key in items:
            path_of(key)
        items = {key: item for key, item in items.items() if paths[key] is not None}
        # The changes leave out what is in folders that others share
        folders = [paths[key] for key, item in items.items() if item[2] == SHARED and paths[key]]
        for folder in folders:
            if folder not in shared or asked != known.get("asked"):
                try:
                    shared[folder] = [(f"{folder}/{path}", *rest) for path, rest in listing(f"{name}:{folder}")[0].items()]
                except RuntimeError:
                    shared.setdefault(folder, [])  # no longer shared, or later
        shared = {folder: shared[folder] for folder in folders}
        save_list(name, [(paths[key], item[2], item[3][:19]) for key, item in items.items() if paths[key]] + sum(shared.values(), []))
    save(store, json.dumps({"form": FORM, "drive": drive, "link": page["@odata.deltaLink"], "items": items, "shared": shared, "asked": asked}))


def listing(where):
    """Path to (is a folder, date) for all that is there, and the folders that could not be
    read. Gentle, because this can be many questions"""
    done = cloud.subprocess.run(
        ["rclone", "--config", str(cloud.CONFIG), "--ask-password=false", "lsf", where, "-R", "--fast-list", "--format", "tp",
         "--separator", "\t", "--checkers", "4", "--tpslimit", "10", "--exclude", "node_modules/**", "--exclude", ".git/**", "--exclude", ".venv/**"],
        capture_output=True, text=True, env=cloud.ENV, timeout=3600, preexec_fn=cloud.end_with_parent)
    entries = {}
    for line in done.stdout.splitlines():
        when, _, path = line.partition("\t")
        entries[path.rstrip("/")] = (path.endswith("/"), when.replace(" ", "T"))
    missed = []
    if done.returncode != 0:
        missed = re.findall(r"ERROR : (.+?): (?:error listing|failed to open directory)", done.stderr)
        if not entries or not missed:
            raise RuntimeError(cloud.reason(done.stderr))
    return entries, missed


def whole(name):
    """Every provider but OneDrive"""
    entries, missed = listing(f"{name}:")
    # What it could not read is still as it was, not gone
    for when, kind, path in read(LISTS / f"{name}.list") if missed else []:
        if any(path.startswith(folder + "/") for folder in missed):
            entries.setdefault(path, (kind == "d", when))
    save_list(name, ((path, *rest) for path, rest in entries.items()))


def connected():
    if not cloud.CONFIG.exists():
        return []
    return [entry.name for entry in os.scandir(cloud.HOME / "Cloud") if entry.name not in cloud.KINDS and os.path.ismount(entry.path)] \
        if (cloud.HOME / "Cloud").is_dir() else []


def update():
    LISTS.mkdir(mode=0o700, parents=True, exist_ok=True)
    with open(LISTS / "lock", "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return  # already being done
        names = connected()
        if not names:
            return
        accounts = json.loads(cloud.rclone("config", "dump"))
        failed = []
        for name in names:
            account = accounts.get(name)
            if not account:
                continue
            by_change = account["type"] == "onedrive" and account.get("region", "global") == "global" and account.get("drive_id")
            tried = LISTS / f"{name}.tried"
            try:
                if time.time() - tried.stat().st_mtime < (CHANGES_AFTER if by_change else WHOLE_AFTER):
                    continue
            except OSError:
                pass
            try:
                changes(name, account["drive_id"]) if by_change else whole(name)
                tried.touch()
            except (RuntimeError, cloud.subprocess.TimeoutExpired) as error:
                failed.append(f"{name}: {error}")
        if failed:
            raise RuntimeError("; ".join(failed))


# Searching

def read(path):
    try:
        with open(path) as lines:
            return [line.rstrip("\n").split("\t", 2) for line in lines]
    except FileNotFoundError:
        return []


def plain(text):
    """Without capitals and accents"""
    text = text.casefold()
    if text.isascii():
        return text
    return "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c))


class Search:
    def __init__(self):
        self.lists = {}  # account to (version, [(plain path, start of its name, date, kind, path)])

    def load(self):
        names = connected()
        for name in names:
            path = LISTS / f"{name}.list"
            try:
                version = path.stat().st_mtime_ns
            except FileNotFoundError:
                continue
            if self.lists.get(name, (None,))[0] != version:
                entries = []
                for when, kind, shown in read(path):
                    simple = plain(shown)
                    entries.append((simple, simple.rfind("/") + 1, when, kind, shown))
                self.lists[name] = (version, entries)
        for name in set(self.lists) - set(names):
            del self.lists[name]

    def find(self, question):
        words = plain(question).split()
        if len("".join(words)) < 2:
            return []
        phrase = " ".join(words)

        def matches():
            for account, (_, entries) in self.lists.items():
                for simple, start, when, kind, shown in entries:
                    if not all(word in simple for word in words):
                        continue
                    name = simple[start:]
                    # At least one word in its own name, or a folder brings everything in it
                    inside = sum(word in name for word in words)
                    if not inside:
                        continue
                    rank = 0 if name.startswith(phrase) else 1 if phrase in name else 2 if inside == len(words) else 3
                    yield (-rank, when, -len(simple)), account, kind, shown

        found = []
        # The best names first, and of those the latest
        for _, account, kind, shown in heapq.nlargest(MOST, matches(), key=lambda m: m[0]):
            folder, _, name = shown.rpartition("/")
            found.append({"name": name, "folder": folder, "account": account, "dir": kind == "d",
                          "path": str(cloud.HOME / "Cloud" / account / shown)})
        return found


def serve():
    search = Search()
    search.load()
    for line in sys.stdin:
        question = line.rstrip("\n")
        search.load()
        print(json.dumps({"question": question, "found": search.find(question)}), flush=True)


if __name__ == "__main__":
    cloud.signal.signal(cloud.signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        match sys.argv[1:]:
            case ["update"]:
                update()
            case ["serve"]:
                serve()
            case _:
                sys.exit(__doc__.strip())
    except RuntimeError as error:
        sys.exit(str(error))
