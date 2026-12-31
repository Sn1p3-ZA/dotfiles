import QtQuick
import Quickshell
import Quickshell.Io

// Renders one file from templates/ into another app's config folder, then runs
// a command so the app picks it up. Writes only when the result has changed.
Scope {
    id: root

    required property string template
    required property string output
    required property var values
    property var reloadCommand: []
    property bool ready: true // false holds the file back until its values are known

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"

    readonly property string rendered: {
        let unknown = ""
        const text = source.text().replace(/\{\{(\w+)\}\}/g, (match, key) => {
            if (root.values[key] === undefined) {
                unknown = key
                return match
            }
            return String(root.values[key])
        })
        if (unknown !== "") {
            console.warn(`templates/${root.template}: unknown value "${unknown}", not written`)
            return ""
        }
        return text
    }

    onRenderedChanged: delay.restart()
    onReadyChanged: delay.restart()
    Component.onCompleted: delay.restart()

    // Several settings can change at once
    Timer {
        id: delay
        interval: 200
        onTriggered: {
            if (root.rendered === "" || !root.ready) {
                return
            }
            target.reload()
            if (target.text() !== root.rendered) {
                target.setText(root.rendered)
            }
        }
    }

    FileView {
        id: source
        path: Quickshell.shellPath("templates/" + root.template)
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: target
        path: root.configHome + "/" + root.output
        blockLoading: true
        printErrors: false
        onSaved: {
            if (root.reloadCommand.length > 0) {
                Quickshell.execDetached(root.reloadCommand)
            }
        }
        onSaveFailed: error => console.warn(`Could not write ${root.output}: ${error}`)
    }
}
