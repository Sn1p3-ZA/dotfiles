#!/usr/bin/env python3
"""Talks to KDE Connect for the phones page.

phones.py list                 Devices as JSON; null when KDE Connect is not running
phones.py ACTION DEVICE        ring, clipboard, files, browse, pair, accept, reject or unpair
"files" asks which files to send. "browse" prints the folder where the device is mounted.
"""
import json
import subprocess
import sys

from gi.repository import Gio, GLib

NAME = "org.kde.kdeconnect"
ROOT = "/modules/kdeconnect"
bus = Gio.bus_get_sync(Gio.BusType.SESSION)


def call(path, interface, method, *args, signature="", wait=5):
    answer = bus.call_sync(
        NAME, path, interface, method, GLib.Variant(f"({signature})", args) if args else None,
        None, Gio.DBusCallFlags.NO_AUTO_START, wait * 1000)
    return answer.unpack()[0] if answer.n_children() else None


def properties(path, interface):
    return call(path, "org.freedesktop.DBus.Properties", "GetAll", interface, signature="s")


def device(key):
    path = f"{ROOT}/devices/{key}"
    info = properties(path, f"{NAME}.device")
    found = {
        "id": key,
        "name": info["name"],
        "type": info["type"],
        "reachable": info["isReachable"],
        "paired": info["isPaired"],
        "asking": info["isPairRequested"],      # we asked it
        "asked": info["isPairRequestedByPeer"],  # it asked us
        "code": info["verificationKey"] if info["isPairRequested"] or info["isPairRequestedByPeer"] else "",
        "can": [],
        "battery": -1,
        "charging": False,
    }
    if found["paired"] and found["reachable"]:
        plugins = call(path, f"{NAME}.device", "loadedPlugins")
        found["can"] = [p.removeprefix("kdeconnect_") for p in plugins]
        if "battery" in found["can"]:
            battery = properties(f"{path}/battery", f"{NAME}.device.battery")
            found["battery"] = battery["charge"]
            found["charging"] = battery["isCharging"]
    return found


def list_devices():
    try:
        keys = call(ROOT, f"{NAME}.daemon", "devices")
    except GLib.Error:
        return None
    found = []
    for key in keys:
        try:
            found.append(device(key))
        except (GLib.Error, KeyError):
            pass  # it left while we were looking
    return sorted(found, key=lambda d: (not d["reachable"], d["name"].lower()))


def send_files(path):
    picked = subprocess.run(
        ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Files to send"],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    files = [f for f in picked.stdout.split("\n") if f]
    if picked.returncode == 0 and files:
        share(path, files)


def share(path, files):
    uris = [Gio.File.new_for_path(f).get_uri() for f in files]
    call(f"{path}/share", f"{NAME}.device.share", "shareUrls", uris, signature="as")


def browse(path):
    sftp = (f"{path}/sftp", f"{NAME}.device.sftp")
    if not call(*sftp, "mountAndWait", wait=40):
        why = call(*sftp, "getMountError") or "The device did not answer"
        if "permission" in why.lower():
            why = "The device does not share its files yet. Open KDE Connect on it and allow file access."
        raise RuntimeError(why)
    # Usually one folder: the phone's own storage
    folders = list(call(*sftp, "getDirectories"))
    print(folders[0] if len(folders) == 1 else call(*sftp, "mountPoint"))


def main(action, key=""):
    if action == "list":
        print(json.dumps(list_devices()))
        return
    path = f"{ROOT}/devices/{key}"
    base = f"{NAME}.device"
    match action:
        case "ring":
            call(f"{path}/findmyphone", f"{base}.findmyphone", "ring")
        case "clipboard":
            call(f"{path}/clipboard", f"{base}.clipboard", "sendClipboard")
        case "files":
            send_files(path)
        case "browse":
            browse(path)
        case "pair":
            call(path, base, "requestPairing")
        case "accept":
            call(path, base, "acceptPairing")
        case "reject":
            call(path, base, "cancelPairing")
        case "unpair":
            call(path, base, "unpair")
        case _:
            sys.exit(__doc__.strip())


if __name__ == "__main__":
    try:
        main(*(sys.argv[1:3] or ["help"]))
    except GLib.Error as error:
        # The object for an action goes away with the connection
        if (Gio.DBusError.get_remote_error(error) or "").endswith((".UnknownObject", ".UnknownMethod")):
            sys.exit("The device is no longer connected")
        sys.exit(error.message.split(": ", 2)[-1])
    except RuntimeError as error:
        sys.exit(str(error))
