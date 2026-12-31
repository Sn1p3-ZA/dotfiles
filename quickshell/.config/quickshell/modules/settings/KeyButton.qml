import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.theme
import qs.modules.ui
import qs.services

// Shows a shortcut. After a click it takes the next keys pressed. Hyprland then leaves
// the keys to this window, or it would act on them.
Button {
    id: root

    property string keys: ""
    property string placeholder: "None"
    property bool listening: false
    property string hint: ""

    signal picked(string keys)

    // Keys by their place on the keyboard, because with Shift a 1 arrives as a !
    readonly property var places: ({
        10: "1", 11: "2", 12: "3", 13: "4", 14: "5", 15: "6", 16: "7", 17: "8", 18: "9", 19: "0",
        20: "minus", 21: "equal", 22: "BackSpace", 23: "Tab", 34: "bracketleft", 35: "bracketright", 36: "Return",
        47: "semicolon", 48: "apostrophe", 49: "grave", 51: "backslash", 59: "comma", 60: "period", 61: "slash", 65: "space",
        67: "F1", 68: "F2", 69: "F3", 70: "F4", 71: "F5", 72: "F6", 73: "F7", 74: "F8", 75: "F9", 76: "F10", 95: "F11", 96: "F12",
        107: "Print", 110: "Home", 111: "up", 112: "Prior", 113: "left", 114: "right", 115: "End", 116: "down", 117: "Next", 118: "Insert", 119: "Delete"
    })

    size: "sm"
    text: listening ? (hint || "Press the keys, Esc stops") : keys !== "" ? Shortcuts.pretty(keys) : placeholder
    variant: listening ? "primary" : "secondary"
    onClicked: {
        hint = ""
        listening = true
        forceActiveFocus()
    }
    onActiveFocusChanged: {
        if (!activeFocus) {
            listening = false
        }
    }

    ShortcutInhibitor {
        window: root.QsWindow.window
        enabled: root.listening
    }

    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        if (!listening) {
            return
        }
        event.accepted = true
        const mods = []
        if (event.modifiers & Qt.MetaModifier) mods.push("SUPER")
        if (event.modifiers & Qt.ControlModifier) mods.push("CTRL")
        if (event.modifiers & Qt.AltModifier) mods.push("ALT")
        if (event.modifiers & Qt.ShiftModifier) mods.push("SHIFT")
        if (event.key === Qt.Key_Escape && mods.length === 0) {
            listening = false
            return
        }
        const letter = event.key >= Qt.Key_A && event.key <= Qt.Key_Z
        const key = letter ? String.fromCharCode(event.key) : places[event.nativeScanCode]
        if (!key) {
            return // a modifier by itself, or a key without a name here
        }
        // Without this, a shortcut could take away a letter or Ctrl+C everywhere
        const strong = mods.includes("SUPER") || (mods.includes("CTRL") && mods.includes("ALT")) || /^(F\d+|Print)$/.test(key)
        if (!strong) {
            hint = "Use Super, or Ctrl and Alt"
            return
        }
        listening = false
        picked(mods.concat([key]).join(" + "))
    }
    Keys.onReleased: event => {
        if (listening) {
            event.accepted = true
        }
    }
}
