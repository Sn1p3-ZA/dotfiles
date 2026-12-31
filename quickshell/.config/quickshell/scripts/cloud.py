#!/usr/bin/env python3
"""Cloud storage accounts, through rclone.

cloud.py list                Accounts and combined folders as JSON; null without rclone
cloud.py space               Space used per account as JSON; asks the providers
cloud.py add                 Reads {"name", "kind", "fields"} as one line of JSON, so that
                             passwords do not show up in the list of processes
cloud.py connect NAME        Shows the account in ~/Cloud, now and after every login
cloud.py disconnect NAME
cloud.py signin NAME         Signs in again through the browser
cloud.py remove NAME         Forgets the account. Files in the cloud stay there
cloud.py setup               rclone's own questions, for every other provider
cloud.py library add KIND NAME FOLDER
                             Shows this folder of the account in ~/Cloud/KIND, together
                             with those of other accounts. KIND is Documents or Pictures,
                             and an empty NAME is this computer
cloud.py library home KIND NAME FOLDER      New files go here
cloud.py library remove KIND NAME FOLDER    Its files stay in the account

The accounts are in ~/.config/rclone/rclone.conf. It is encrypted, with a key that is
kept in the keyring. cloud-mount@.service does the mounting,
and cloud-library.py the combined folders.
"""
import ctypes
import http.client
import json
import os
import re
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from importlib.util import find_spec
from pathlib import Path

HOME = Path.home()
CONFIG = HOME / ".config/rclone/rclone.conf"
CACHE = HOME / ".cache/rclone"
ADDING = CONFIG.with_name("adding")  # "pid name" while an account is being added
MOUNTS = CONFIG.with_name("mounts")  # settings per account for cloud-mount@.service
LIBRARY = CONFIG.with_name("library.json")  # {kind: [{"account", "folder"}]}, the home first
KINDS = ("Documents", "Pictures", "Videos", "Music")  # names that ~/Cloud keeps for these
OFFERED = KINDS[:2]
PLACES = HOME / ".local/share/user-places.xbel"  # the sidebar of Dolphin and other KDE apps
KEY = ["app", "desktop-cloud", "key", "rclone-config"]
NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]{0,30}")
BROWSER = ("drive", "onedrive", "dropbox", "box", "pcloud", "jottacloud")  # sign in there
ENV = os.environ | {"RCLONE_PASSWORD_COMMAND": "/usr/bin/secret-tool lookup " + " ".join(KEY)}


def reason(text):
    """The last line of what a program said, without rclone's date and level"""
    lines = [line for line in text.strip().splitlines() if line.strip()]
    if not lines:
        return "That did not work"
    line = re.sub(r"^([\d/]+ [\d:]+ )?[A-Z]+(\+\d+)?\s*: (Fatal error: )?", "", lines[-1]).strip()
    line = re.sub(r"^Failed to [^:]*: ", "", line)
    if re.search(r"invalid_grant|token (has )?expired|empty token|couldn't fetch token", line, re.I):
        return "The sign-in has expired. Sign in again."
    if "knownhosts: key is unknown" in line:
        return "This server is new here. Connect to it once with ssh in a terminal, then try again."
    if re.search(r"401 Unauthorized|unable to authenticate|InvalidAccessKeyId|SignatureDoesNotMatch", line, re.I):
        return "The user name, password or key is not right"
    if re.search(r"no such host|network is unreachable|connection refused|i/o timeout", line, re.I):
        return "The server cannot be reached"
    if "is not empty" in line:
        return "Its folder in ~/Cloud already holds files. Move them somewhere else first."
    return line[:300]


def end_with_parent():
    """A sign-in that nobody waits for would keep the next one from starting"""
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG


def run(command, wait=60, **more):
    try:
        done = subprocess.run(command, capture_output=True, text=True, env=ENV, timeout=wait, preexec_fn=end_with_parent, **more)
    except subprocess.TimeoutExpired:
        raise RuntimeError("No answer in time. Is there a network connection?") from None
    if done.returncode != 0:
        raise RuntimeError(reason(done.stderr))
    return done.stdout


def rclone(*args, wait=60):
    # Without a terminal it must fail, not ask
    return run(["rclone", "--config", str(CONFIG), "--ask-password=false", *args], wait)


def systemctl(*args, wait=120):
    return run(["systemctl", "--user", *args], wait)


def unit(name):
    return f"cloud-mount@{name}.service"


def prepare():
    """Makes the encrypted config the first time"""
    if CONFIG.exists() and CONFIG.stat().st_size > 0:
        return
    CONFIG.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    found = subprocess.run(["secret-tool", "lookup", *KEY], capture_output=True, text=True)
    if not found.stdout.strip():
        run(["secret-tool", "store", "--label=Cloud storage accounts (rclone)", *KEY], input=secrets.token_urlsafe(32))
    rclone("config", "encryption", "set")


def remotes():
    if not CONFIG.exists():
        return []
    return json.loads(rclone("listremotes", "--json") or "[]") or []


def being_added():
    """The account that is being added now, or "". When that was cut off, such as by a
    restart of the shell, what it left behind is removed."""
    try:
        pid, name = ADDING.read_text().split()
    except (OSError, ValueError):
        return ""
    try:
        if b"cloud.py" in Path(f"/proc/{pid}/cmdline").read_bytes():
            return name
    except OSError:
        pass
    rclone("config", "delete", name)
    ADDING.unlink(missing_ok=True)
    return ""


def waiting(name):
    """Files that were changed here and are not uploaded yet"""
    count = 0
    for file in (CACHE / "vfsMeta" / name).rglob("*"):
        try:
            if file.is_file() and json.loads(file.read_text()).get("Dirty"):
                count += 1
        except (OSError, ValueError):
            pass  # being written or just removed
    return count


def last_error(name):
    log = subprocess.run(
        ["journalctl", "--user", "--unit", unit(name), "--lines=30", "--output=cat"],
        capture_output=True, text=True).stdout
    lines = [line for line in log.splitlines() if re.search(r"CRITICAL|ERROR", line)]
    return reason(lines[-1]) if lines else "It could not be connected"


def account(remote):
    name = remote["name"]
    shown = dict(line.split("=", 1) for line in systemctl(
        "show", unit(name), "--property=ActiveState,SubState,UnitFileState").splitlines())
    state = {"active": "on", "activating": "connecting", "failed": "problem"}.get(shown["ActiveState"], "off")
    if shown["SubState"].startswith("auto-restart"):
        state = "problem"
    return {
        "name": name,
        "type": remote["type"],
        "browser": remote["type"] in BROWSER,
        "state": state,
        "folder": str(HOME / "Cloud" / name),
        "waiting": waiting(name),
        "problem": last_error(name) if state == "problem" else "",
    }


def library():
    try:
        return json.loads(LIBRARY.read_text())
    except FileNotFoundError:
        return {}


def save_library(kind, chosen):
    """Writes the choice and starts or stops the combined folder. A running one reads it by itself"""
    found = library() | {kind: chosen}
    part = LIBRARY.with_suffix(".part")
    part.write_text(json.dumps(found, indent=2) + "\n")
    part.replace(LIBRARY)
    service = f"cloud-library@{kind}.service"
    if chosen:
        systemctl("enable", service)
        systemctl("start", service)
    else:
        systemctl("disable", service)
        systemctl("stop", service)
    sidebar(kind, bool(chosen))


def sidebar(kind, wanted):
    """Keeps the combined folder in the sidebar of the file manager"""
    try:
        text = PLACES.read_text()
    except OSError:
        return  # it makes this file itself the first time
    link = (HOME / "Cloud" / kind).as_uri()
    entry = f""" <bookmark href="{link}">
  <title>{kind} everywhere</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-{kind.lower()}"/>
   </metadata>
  </info>
 </bookmark>
"""
    there = f'href="{link}"' in text
    if wanted and not there and "</xbel>" in text:
        text = text.replace("</xbel>", entry + "</xbel>")
    elif not wanted and there:
        text = re.sub(rf' *<bookmark href="{re.escape(link)}">.*?</bookmark>\n?', "", text, flags=re.S)
    else:
        return
    part = PLACES.with_suffix(".part")
    part.write_text(text)
    part.replace(PLACES)


def real_folder(name, folder):
    """The folder as the account spells it, because ~/Cloud minds capitals"""
    here = top = HOME / "Cloud" / name if name else HOME
    if name and not os.path.ismount(here):
        raise RuntimeError(f"Connect {name} first")
    parts = [part for part in folder.split("/") if part.strip()]
    if not parts or ".." in parts or "." in parts:
        raise RuntimeError("Fill in a folder of the account, such as Documents")
    if not name and parts[0].lower() == "cloud":
        raise RuntimeError("~/Cloud cannot be part of itself")
    for part in parts:
        try:
            names = [entry.name for entry in os.scandir(here) if entry.is_dir()]
        except OSError:
            raise RuntimeError(f"{name or 'This computer'} does not answer") from None
        match = part if part in names else next((n for n in names if n.lower() == part.lower()), None)
        if not match:
            raise RuntimeError(f"{name or 'This computer'} has no folder {folder}. Make it first, or check the spelling.")
        here /= match
    return str(here.relative_to(top))


def change_library(action, kind, name, folder):
    if kind not in OFFERED:
        raise RuntimeError("There is no such combined folder")
    chosen = library().get(kind, [])
    if action == "add":
        if not find_spec("mfusepy"):
            raise RuntimeError("python-mfusepy is not installed")
        folder = real_folder(name, folder)
        for other in chosen:
            a, b = folder.lower() + "/", other["folder"].lower() + "/"
            if other["account"] == name and (a.startswith(b) or b.startswith(a)):
                raise RuntimeError(f"{other['folder']} of {name or 'this computer'} is already in it")
        return save_library(kind, chosen + [{"account": name, "folder": folder}])
    this = {"account": name, "folder": folder}
    if this not in chosen:
        raise RuntimeError("That folder is not in it")
    chosen.remove(this)
    save_library(kind, [this] + chosen if action == "home" else chosen)


def combined(accounts):
    states = {a["name"]: a["state"] for a in accounts}
    return [{
        "kind": kind,
        "path": str(HOME / "Cloud" / kind),
        "on": os.path.ismount(HOME / "Cloud" / kind),
        "folders": [c | {"on": c["account"] == "" or states.get(c["account"]) == "on"} for c in chosen],
    } for kind, chosen in library().items() if chosen]


def list_all():
    accounts = list_accounts()
    return None if accounts is None else {"accounts": accounts, "library": combined(accounts)}


def list_accounts():
    if not shutil.which("rclone"):
        return None
    unfinished = being_added()
    # Names made with "rclone config" can hold characters that a unit cannot
    return sorted((account(r) for r in remotes() if NAME.fullmatch(r["name"]) and r["name"] != unfinished), key=lambda a: a["name"].lower())


def space():
    def ask(name):
        try:
            about = json.loads(rclone("about", f"{name}:", "--json", "--retries=1", "--low-level-retries=1", wait=25))
            return name, {"used": about.get("used", -1), "total": about.get("total", -1), "problem": ""}
        except RuntimeError as error:
            # Many servers and all S3 storage cannot tell
            text = str(error)
            quiet = re.search(r"doesn't support about", text, re.I)
            return name, {"used": -1, "total": -1, "problem": "" if quiet else text}

    names = [r["name"] for r in remotes() if NAME.fullmatch(r["name"])]
    with ThreadPoolExecutor(8) as pool:
        return dict(pool.map(ask, names))


def options(kind, fields):
    """rclone's type and options for what was filled in"""
    def need(key, text):
        if not fields.get(key):
            raise RuntimeError(text)
        return fields[key]

    def address():
        url = need("url", "Fill in the address").rstrip("/")
        return url if re.match(r"https?://", url) else "https://" + url

    match kind:
        case "drive":
            return "drive", {
                "scope": "drive",
                "client_id": need("client_id", "Google needs a client ID of your own"),
                "client_secret": need("client_secret", "Fill in the client secret too"),
            }
        case "onedrive" | "dropbox":
            return kind, {}
        case "nextcloud":
            url, user = address(), need("user", "Fill in the user name")
            if "/remote.php/" not in url:
                url += f"/remote.php/dav/files/{user}"
            return "webdav", {"vendor": "nextcloud", "url": url, "user": user, "pass": need("pass", "Fill in the app password")}
        case "webdav":
            return "webdav", {"vendor": "other", "url": address(), "user": fields.get("user", ""), "pass": fields.get("pass", "")}
        case "sftp":
            found = {
                "host": need("host", "Fill in the server"),
                "user": need("user", "Fill in the user name"),
                "port": fields.get("port") or "22",
                # Without this rclone would trust any server that answers
                "known_hosts_file": str(HOME / ".ssh/known_hosts"),
            }
            if fields.get("key_file"):
                key = Path(fields["key_file"]).expanduser()
                if not key.is_file():
                    raise RuntimeError(f"There is no key at {key}")
                return "sftp", found | {"key_file": str(key)}
            return "sftp", found | {"pass": need("pass", "Fill in a key file or a password")}
        case "s3":
            end = fields.get("endpoint", "")
            maker = "AWS" if not end else "Cloudflare" if "r2.cloudflarestorage.com" in end else "Other"
            return "s3", {
                "provider": maker,
                "endpoint": end,
                "region": fields.get("region") or ("auto" if maker == "Cloudflare" else "us-east-1" if maker == "AWS" else ""),
                "access_key_id": need("access_key_id", "Fill in the access key"),
                "secret_access_key": need("secret_access_key", "Fill in the secret key"),
            }
    raise RuntimeError("Unknown kind of account")


class Socket(http.client.HTTPConnection):
    def __init__(self, path, wait):
        super().__init__("localhost", timeout=wait)
        self.path = path

    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(self.timeout)
        self.sock.connect(self.path)


def onedrive(token):
    """What rclone has to know for OneDrive. Its own questions offer Microsoft's hidden
    drives first, and never end when the answer is one of those."""
    ask = urllib.request.Request(
        "https://graph.microsoft.com/v1.0/me/drive?$select=id,driveType",
        headers={"Authorization": "Bearer " + json.loads(token)["access_token"]})
    try:
        with urllib.request.urlopen(ask, timeout=30) as answer:
            drive = json.load(answer)
    except OSError:
        raise RuntimeError("Microsoft did not say where this account's files are. Try again") from None
    return {"token": token, "region": "global", "drive_id": drive["id"], "drive_type": drive["driveType"]}


def browser_token(kind):
    found = re.search(r"^\{.*\}$", rclone("authorize", kind, wait=300), re.M)
    if not found:
        raise RuntimeError("The sign-in was not finished")
    return found[0]


def create(name, kind, values):
    """Through rclone's own server on a private socket, because "rclone config create"
    only takes passwords as arguments. For a browser sign-in this waits until it is done."""
    with tempfile.TemporaryDirectory(dir=os.environ.get("XDG_RUNTIME_DIR")) as folder:
        path = f"{folder}/rclone.sock"
        server = subprocess.Popen(
            ["rclone", "rcd", "--config", str(CONFIG), "--ask-password=false", "--rc-addr", f"unix://{path}", "--rc-no-auth"],
            env=ENV, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, preexec_fn=end_with_parent)
        try:
            for _ in range(100):
                if os.path.exists(path):
                    break
                if server.poll() is not None:
                    raise RuntimeError("rclone could not read its config. Is the keyring unlocked?")
                time.sleep(0.1)
            link = Socket(path, 300)
            body = {"name": name, "type": kind, "parameters": values, "opt": {"obscure": True, "nonInteractive": kind == "onedrive"}}
            link.request("POST", "/config/update" if kind == "onedrive" and name in (r["name"] for r in remotes()) else "/config/create", json.dumps(body), {"Content-Type": "application/json"})
            answer = link.getresponse()
            text = answer.read()
            if answer.status != 200:
                raise RuntimeError(reason(json.loads(text).get("error", "")))
        except TimeoutError:
            raise RuntimeError("The sign-in was not finished within 5 minutes") from None
        finally:
            server.terminate()
            server.wait()


def check(name):
    rclone("lsf", f"{name}:", "--max-depth=1", "--retries=1", "--low-level-retries=2", "--contimeout=15s", wait=60)


def add(request):
    name = request["name"].strip()
    if not NAME.fullmatch(name):
        raise RuntimeError("Use letters, numbers, - and _ for the name")
    if name.lower() in (k.lower() for k in KINDS):
        raise RuntimeError(f"~/Cloud/{name.capitalize()} is for the files of all accounts. Use another name")
    kind, values = options(request["kind"], {k: v.strip() for k, v in request["fields"].items()})
    prepare()
    if being_added():
        raise RuntimeError("Another account is still being added")
    if name.lower() in (r["name"].lower() for r in remotes()):
        raise RuntimeError(f"There is already an account called {name}")
    ADDING.write_text(f"{os.getpid()} {name}")
    try:
        if kind == "onedrive":
            values = onedrive(browser_token(kind))
        create(name, kind, {k: v for k, v in values.items() if v != ""})
        check(name)
    except BaseException:  # also when it is cancelled
        rclone("config", "delete", name)
        raise
    finally:
        ADDING.unlink(missing_ok=True)
    connect(name)


def remember(name):
    """A large folder can take a minute to list. A provider that tells what changed is asked
    only once; the others again after 5 minutes, which is what rclone does by itself"""
    try:
        tells = json.loads(rclone("backend", "features", f"{name}:"))["Features"].get("ChangeNotify")
    except (RuntimeError, ValueError, KeyError):
        return  # as it was
    MOUNTS.mkdir(mode=0o700, exist_ok=True)
    file = MOUNTS / f"{name}.env"
    if tells:
        file.write_text("RCLONE_DIR_CACHE_TIME=1000h\n")
    else:
        file.unlink(missing_ok=True)


def connect(name):
    if name in KINDS:
        raise RuntimeError(f"~/Cloud/{name} is for the files of all accounts. Give this account another name")
    remember(name)
    try:
        systemctl("start", unit(name))
    except RuntimeError:
        why = last_error(name)
        systemctl("stop", unit(name))
        raise RuntimeError(why) from None
    systemctl("enable", unit(name))


def disconnect(name):
    systemctl("disable", unit(name))
    systemctl("stop", unit(name))


def sign_in(name):
    if next(r["type"] for r in remotes() if r["name"] == name) == "onedrive":
        create(name, "onedrive", onedrive(browser_token("onedrive")))
    else:
        rclone("config", "update", name, "config_refresh_token=true", wait=300)
    check(name)
    systemctl("restart", unit(name))
    systemctl("enable", unit(name))


def remove(name):
    left = waiting(name)
    if left:
        raise RuntimeError(f"{left} changed file{'s are' if left > 1 else ' is'} not uploaded yet. Connect the account and wait for that first.")
    disconnect(name)
    for kind, chosen in library().items():
        if any(c["account"] == name for c in chosen):
            save_library(kind, [c for c in chosen if c["account"] != name])
    rclone("config", "delete", name)
    (MOUNTS / f"{name}.env").unlink(missing_ok=True)
    for file in (HOME / ".cache/desktop-cloud").glob(f"{name}.*"):  # its list of names, for searching
        file.unlink()
    # Only the downloaded copies; the account is no longer mounted
    for part in ("vfs", "vfsMeta"):
        shutil.rmtree(CACHE / part / name, ignore_errors=True)


def main(action="help", name="", *more):
    if action == "library" and name in ("add", "home", "remove") and len(more) == 3:
        return change_library(name, *more)
    if action in ("connect", "disconnect", "signin", "remove") and not (
            NAME.fullmatch(name) and name in (r["name"] for r in remotes())):
        raise RuntimeError("There is no such account")
    match action:
        case "list":
            print(json.dumps(list_all()))
        case "space":
            print(json.dumps(space()))
        case "add":
            add(json.loads(sys.stdin.readline()))
        case "connect":
            connect(name)
        case "disconnect":
            disconnect(name)
        case "signin":
            sign_in(name)
        case "remove":
            remove(name)
        case "setup":
            prepare()
            subprocess.run(["rclone", "--config", str(CONFIG), "config"], env=ENV)
        case _:
            sys.exit(__doc__.strip())


if __name__ == "__main__":
    # So that a cancelled sign-in still cleans up after itself
    signal.signal(signal.SIGTERM, lambda *_: sys.exit("Cancelled"))
    try:
        main(*sys.argv[1:])
    except RuntimeError as error:
        sys.exit(str(error))
