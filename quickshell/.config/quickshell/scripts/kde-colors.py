#!/usr/bin/env python3
"""Copies the colours of the Desktop colour scheme into kdeglobals.

Dolphin finds the scheme by name, but apps such as KDE Connect only read kdeglobals.
KDE apps also save their own settings there, so everything else in it stays.
"""
import os
import re
import tempfile
from pathlib import Path

HOME = Path.home()
SCHEME = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "color-schemes/Desktop.colors"
TARGET = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "kdeglobals"
OURS = re.compile(r"\[(Colors|ColorEffects|WM)\b")


def sections(text):
    """The text cut before every [header]."""
    return [part for part in re.split(r"(?m)^(?=\[)", text) if part.strip()]


old = TARGET.read_text() if TARGET.exists() else ""
kept = [part.strip() for part in sections(old) if not OURS.match(part)]
colours = [part.strip() for part in sections(SCHEME.read_text()) if OURS.match(part)]
new = "\n\n".join(kept + colours) + "\n"

if new != old:
    # In one step, so an app never reads half a file
    with tempfile.NamedTemporaryFile("w", dir=TARGET.parent, prefix=".kdeglobals-", delete=False) as file:
        file.write(new)
    os.replace(file.name, TARGET)
