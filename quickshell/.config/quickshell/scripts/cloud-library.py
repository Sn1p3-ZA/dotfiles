#!/usr/bin/env python3
"""One folder that shows the same kind of folder from several cloud accounts, and from this
computer, together.

cloud-library.py Pictures    Mounts ~/Cloud/Pictures; cloud-library@.service runs it

~/.config/rclone/library.json says which folders, and cloud.py writes it. The first one is
the home of new files. Nothing is copied: every file is read and written in the folder of
its own account in ~/Cloud, where rclone does the rest. An account without a name is this
computer, and its folder is in the home folder.

- A folder that several accounts have is shown once, with the files of all of them.
- When two accounts have a file with the same name, the first keeps it, and the other is
  shown as "name (account).txt".
- A new file goes to the account that has its folder. At the top that is the home.
- A changed file stays in its account, also when a program saves it by replacing it.
- A link on this computer stays a link, so that removing it does not touch what it points to.
- An account that is not connected is left out, and nothing is written in its place.
"""
import errno
import json
import os
import re
import shutil
import socket
import stat
import sys
import threading
import time
from collections import namedtuple
from pathlib import Path

# It would take FUSE 2 when that is there too
os.environ.setdefault("FUSE_LIBRARY_PATH", "/usr/lib/libfuse3.so")
import mfusepy  # noqa: E402

CLOUD = Path.home() / "Cloud"
HERE = ""  # the account that is this computer
CONFIG = Path.home() / ".config/rclone/library.json"
NOREPLACE = 1  # flags of renameat2
REMEMBER = 60  # seconds
MOUNTS = CONFIG.with_name("mounts")
CLUTTER = {"node_modules", ".git", ".venv", "site-packages", "__pycache__"}
STAT = ("st_mode", "st_nlink", "st_uid", "st_gid", "st_size", "st_blocks")

Place = namedtuple("Place", "account label root")   # a folder in an account
Found = namedtuple("Found", "place path info")      # a file or folder in a place


def fail(code):
    raise mfusepy.FuseOSError(code)


def is_dir(found):
    return stat.S_ISDIR(found.info.st_mode)


class Library(mfusepy.Operations):
    use_ns = True

    def __init__(self, kind):
        self.kind = kind
        self.seen = None       # version of the config that was read
        self.places = []
        self.gone = {}         # shown path to where a file was until just now
        self.guard = threading.Lock()
        self.listings = {}     # what was in the folders that are being read

    # Where things are

    def all(self):
        """Read again when it changes, so that open files survive a change in Settings"""
        info = os.stat(CONFIG)
        version = (info.st_mtime_ns, info.st_ino)
        with self.guard:
            if version != self.seen:
                chosen = json.loads(CONFIG.read_text()).get(self.kind, [])
                names = [c["account"] for c in chosen]

                def place(account, folder):
                    label = "this computer" if account == HERE else account
                    if names.count(account) > 1:
                        label += " " + folder.replace("/", " ")
                    return Place(account, label, str((Path.home() if account == HERE else CLOUD / account) / folder))

                self.places = [place(c["account"], c["folder"]) for c in chosen]
                self.seen = version
            return self.places

    def connected(self, place):
        if place.account == HERE:
            return True
        # Without a mount there, it would be an ordinary folder that is never uploaded
        try:
            return os.stat(CLOUD / place.account).st_dev != os.stat(CLOUD).st_dev
        except OSError:
            return False

    def online(self):
        return [p for p in self.all() if self.connected(p)]

    def hits(self, path):
        """Everything with exactly this name, the home first"""
        found, problem = [], None
        for place in self.online():
            try:
                found.append(Found(place, path, os.lstat(place.root + path)))
            except (FileNotFoundError, NotADirectoryError):
                pass
            except OSError as error:
                problem = error
        if not found and problem:
            raise problem  # "not there" would be a guess
        return found

    def names(self, path):
        """Shown name to (place, real name, is a folder, is a link) for what is in a folder"""
        entries = {}
        for place in self.online():
            try:
                with os.scandir(place.root + path) as listing:
                    for entry in listing:
                        entries.setdefault(entry.name, []).append((place, entry.name, entry.is_dir(follow_symlinks=False), entry.is_symlink()))
            except OSError:
                pass  # not in this account, or it does not answer
        shown = {}
        for name in sorted(entries):
            same = entries[name]
            first = next((e for e in same if e[2]), same[0])  # folders go before files
            shown[name] = first
            for entry in same:
                if entry is first or entry[2]:
                    continue
                stem, end = os.path.splitext(name)
                label, count = f"{stem} ({entry[0].label}){end}", 2
                while label in entries or label in shown:
                    label, count = f"{stem} ({entry[0].label} {count}){end}", count + 1
                shown[label] = entry
        return shown

    def find(self, path):
        found = self.hits(path)
        if found:
            return next((f for f in found if is_dir(f)), found[0])
        parent, name = os.path.split(path)
        if "(" in name:
            entry = self.names(parent.rstrip("/")).get(name)
            if entry:
                real = parent.rstrip("/") + "/" + entry[1]
                return Found(entry[0], real, os.lstat(entry[0].root + real))
        fail(errno.ENOENT)

    def find_or_none(self, path):
        try:
            return self.find(path)
        except OSError as error:
            if error.errno == errno.ENOENT:
                return None
            raise

    def real(self, path):
        found = self.find(path)
        return found.place.root + found.path

    def forget(self, path, found):
        """Programs save by moving the old file away and making a new one. That has to end
        up in the same account."""
        now = time.monotonic()
        with self.guard:
            self.gone = {p: g for p, g in self.gone.items() if now - g[2] < REMEMBER}
            self.gone[path] = (found.place, found.path, now)

    def was(self, path):
        with self.guard:
            place, real, when = self.gone.get(path, (None, None, 0))
        if place in self.all() and time.monotonic() - when < REMEMBER and self.connected(place) \
                and os.path.isdir(os.path.dirname(place.root + real)) and not os.path.lexists(place.root + real):
            return place, real
        return None

    def new(self, path):
        """The place and real path for something new"""
        before = self.was(path)
        if before:
            return before
        parent = os.path.dirname(path)
        if parent != "/":
            for found in self.hits(parent):
                if is_dir(found):
                    return found.place, path
            fail(errno.ENOENT)
        home = next(iter(self.all()), None)
        if not home or not self.connected(home):
            fail(errno.EHOSTDOWN)  # rather than quietly somewhere else
        os.makedirs(home.root, exist_ok=True)
        return home, path

    # Looking

    def init(self, path):
        address = os.environ.get("NOTIFY_SOCKET")
        if address:
            with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as link:
                link.sendto(b"READY=1", "\0" + address[1:] if address[0] == "@" else address)
        threading.Thread(target=self.look_ahead, daemon=True).start()

    def look_ahead(self):
        """Lists every folder once, one at a time, because the first time can take a minute.
        Only where rclone remembers it; see remember() in cloud.py"""
        done = {}  # root to the mount it was done for
        while True:
            for place in self.online():
                try:
                    mount = os.stat(CLOUD / place.account).st_dev
                    if place.account == HERE or done.get(place.root) == mount or not (MOUNTS / f"{place.account}.env").exists():
                        continue
                    done[place.root] = mount
                    for _, folders, _ in os.walk(place.root):
                        folders[:] = [f for f in folders if f not in CLUTTER]
                        if not self.connected(place):
                            break
                except OSError:
                    pass
            time.sleep(20)

    def getattr(self, path, fh=None):
        if fh is not None:
            info = os.fstat(fh)
        elif path == "/":
            info = os.lstat(CLOUD)
        else:
            info = self.find(path).info
        return {key: getattr(info, key) for key in STAT} | {
            "st_atime": info.st_atime_ns, "st_mtime": info.st_mtime_ns, "st_ctime": info.st_ctime_ns}

    def opendir(self, path):
        path = path.rstrip("/")
        if path and not any(is_dir(f) for f in self.hits(path)):
            fail(errno.ENOENT)
        names = self.names(path)
        with self.guard:
            handle = max(self.listings, default=0) + 1
            self.listings[handle] = names
        return handle

    def readdir(self, path, fh):
        yield from (".", "..")
        for name, entry in self.listings[fh].items():
            yield name, stat.S_IFDIR if entry[2] else stat.S_IFLNK if entry[3] else stat.S_IFREG, 0

    def releasedir(self, path, fh):
        with self.guard:
            del self.listings[fh]

    def readlink(self, path):
        real = self.real(path)
        # From here, a relative one would point somewhere else
        return os.path.join(os.path.dirname(real), os.readlink(real))

    def statfs(self, path):
        # Of the home, because that is where a copy would go
        place = next(iter(self.online()), None)
        info = os.statvfs(CLOUD / place.account if place else CLOUD)
        return {key: getattr(info, key) for key in (
            "f_bsize", "f_frsize", "f_blocks", "f_bfree", "f_bavail", "f_files", "f_ffree", "f_favail", "f_namemax")}

    # Files

    def open(self, path, flags):
        # The kernel already gives the place to write for O_APPEND
        return os.open(self.real(path), flags & ~os.O_APPEND)

    def create(self, path, mode, flags):
        found = self.find_or_none(path)
        place, real = (found.place, found.path) if found else self.new(path)
        return os.open(place.root + real, (flags & ~os.O_APPEND) | os.O_CREAT, mode)

    def read(self, path, size, offset, fh):
        return os.pread(fh, size, offset)

    def write(self, path, data, offset, fh):
        return os.pwrite(fh, data, offset)

    def flush(self, path, fh):
        os.close(os.dup(fh))  # so that a failed save is told to the program

    def fsync(self, path, datasync, fh):
        os.fsync(fh)

    def release(self, path, fh):
        os.close(fh)

    def truncate(self, path, length, fh=None):
        os.truncate(self.real(path) if fh is None else fh, length)

    def utimens(self, path, times=None):
        os.utime(self.real(path), ns=times or (time.time_ns(),) * 2, follow_symlinks=False)

    def chmod(self, path, mode):
        os.chmod(self.real(path), mode)

    def chown(self, path, uid, gid):
        os.chown(self.real(path), uid, gid)

    def unlink(self, path):
        found = self.find(path)
        os.unlink(found.place.root + found.path)
        self.forget(path, found)

    # Folders

    def mkdir(self, path, mode):
        if self.find_or_none(path):
            fail(errno.EEXIST)
        place, real = self.new(path)
        os.mkdir(place.root + real, mode)

    def rmdir(self, path):
        if self.names(path):
            fail(errno.ENOTEMPTY)
        for found in self.hits(path):
            if is_dir(found):
                os.rmdir(found.place.root + path)

    # Moving

    def rename(self, old, new, flags=0):
        if flags & ~NOREPLACE:
            fail(errno.EINVAL)
        source, target = self.find(old), self.find_or_none(new)
        if target and flags & NOREPLACE:
            fail(errno.EEXIST)
        if is_dir(source):
            return self.rename_folder(old, new, target)
        if target and is_dir(target):
            fail(errno.EISDIR)
        # In place of a file: in that file's account. Otherwise it stays in its own
        place, real = (target.place, target.path) if target else self.was(new) or (source.place, new)
        start, end = source.place.root + source.path, place.root + real
        if place == source.place:
            os.makedirs(os.path.dirname(end), exist_ok=True)
            os.rename(start, end)
        else:
            self.carry(start, end)
        self.forget(old, source)

    def carry(self, start, end):
        """To another account. The original goes last"""
        if os.path.islink(start):
            fail(errno.EPERM)  # a cloud has no links. With EXDEV, mv would first remove the target
        part = os.path.join(os.path.dirname(end), f".{os.path.basename(end)}.{os.getpid()}-{threading.get_ident()}.part")
        try:
            with open(start, "rb") as source, open(part, "xb") as copy:
                shutil.copyfileobj(source, copy, 1024 * 1024)
                copy.flush()
                info = os.fstat(source.fileno())
                if os.fstat(copy.fileno()).st_size != info.st_size:
                    fail(errno.EIO)
                # Before it closes, because then the upload starts
                os.utime(copy.fileno(), ns=(info.st_atime_ns, info.st_mtime_ns))
            os.rename(part, end)
        except BaseException:
            if os.path.lexists(part):
                os.unlink(part)
            raise
        os.unlink(start)

    def rename_folder(self, old, new, target):
        if target and not is_dir(target):
            fail(errno.ENOTDIR)
        if target and self.names(new):
            fail(errno.ENOTEMPTY)
        for found in self.hits(new) if target else []:
            if is_dir(found):
                os.rmdir(found.place.root + new)
        done = []
        try:
            for found in self.hits(old):
                if is_dir(found):
                    root = found.place.root
                    os.makedirs(os.path.dirname(root + new), exist_ok=True)
                    os.rename(root + old, root + new)
                    done.append(root)
        except OSError:
            for root in done:  # not half of it under another name
                os.rename(root + new, root + old)
            raise


class Mount(mfusepy.FUSE):
    def rename_fuse_3(self, old, new, flags):
        # The library drops the flags, and then "do not replace" would replace
        return self.operations.rename(os.fsdecode(old), os.fsdecode(new), flags)


if __name__ == "__main__":
    if len(sys.argv) != 2 or not re.fullmatch(r"[A-Z][a-z]+", sys.argv[1]):
        sys.exit(__doc__.strip())
    try:
        Mount(Library(sys.argv[1]), str(CLOUD / sys.argv[1]), foreground=True, fsname="cloud-library", subtype="cloud")
    except RuntimeError as error:
        sys.exit(error.args[0])  # 8 when it was told to stop
