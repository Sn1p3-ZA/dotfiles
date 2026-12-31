pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Private values in local.json, which git ignores. See local.example.json.
Singleton {
    id: root

    property alias place: adapter.place
    property alias aiKey: adapter.aiKey

    readonly property bool hasPlace: place.name !== ""

    function setPlace(name, latitude, longitude) {
        place.name = name
        place.latitude = latitude
        place.longitude = longitude
        file.writeAdapter()
    }

    function setAiKey(key) {
        adapter.aiKey = key.trim()
        file.writeAdapter()
    }

    // Only the user may read the key. Never call this from onLoaded: it changes the
    // file's permissions, which counts as a change, and so loads the file again forever.
    function protect() {
        Quickshell.execDetached(["chmod", "600", file.path])
    }

    Component.onCompleted: protect()

    FileView {
        id: file
        path: Quickshell.shellPath("local.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onSaved: root.protect()

        JsonAdapter {
            id: adapter

            property JsonObject place: JsonObject {
                property string name: ""
                property real latitude: 0
                property real longitude: 0
            }
            property string aiKey: ""
        }
    }
}
