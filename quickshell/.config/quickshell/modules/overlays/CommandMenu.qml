import QtQuick
import Quickshell

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Type to find anything the shell can do, a file in the cloud, or a sum such as 20 usd in eur.
// Arrow keys and Enter, or the mouse. With Shift, a file is shown in its folder.
PanelSurface {
    name: "commands"
    middle: true
    panelWidth: 620

    content: Item {
        id: root

        readonly property int rows: 11
        readonly property bool solved: Calculator.answer !== "" && Calculator.question === input.text
        readonly property var found: (solved ? [{
            group: "Enter copies it", name: Calculator.answer, icon: "copy", words: "",
            run: () => Quickshell.execDetached(["wl-copy", "--", Calculator.answer])
        }] : []).concat(Commands.find(input.text), files)
        readonly property var files: CloudFiles.found.map(file => ({
            group: file.account + (file.folder !== "" ? " / " + file.folder.split("/").join(" / ") : ""), name: file.name, file: file, hint: "",
            icon: file.dir ? "folder" : /\.(jpe?g|png|gif|webp|heic|svg|bmp|tiff?)$/i.test(file.name) ? "image" : "file-text"
        }))
        property bool closing: false
        property bool moved: false // chosen by hand since the last key

        function runCurrent(inFolder) {
            if (list.currentIndex >= 0 && list.currentIndex < found.length) {
                start(found[list.currentIndex], inFolder)
            }
        }

        function start(command, inFolder) {
            if (command.file) {
                Panels.close()
                CloudFiles.open(command.file, inFolder)
            } else if (solved && command === found[0]) {
                command.run()
                Panels.close()
            } else {
                Commands.run(command)
            }
        }

        function move(by) {
            moved = true
            list.currentIndex = Math.max(0, Math.min(found.length - 1, list.currentIndex + by))
        }

        // Always as tall as a full list, so the panel does not jump while typing
        implicitHeight: list.y + rows * Styling.controls.height
        // Files are found a moment later, and must not undo a choice
        onFoundChanged: {
            if (closing) {
                return
            }
            const kept = moved ? list.currentIndex : 0
            Qt.callLater(() => {
                list.currentIndex = Math.min(kept, list.count - 1)
                if (kept === 0) {
                    list.positionViewAtBeginning()
                }
            })
        }
        Component.onCompleted: {
            Shortcuts.refresh()
            Comfort.refresh()
            Games.refresh()
            CloudFiles.start()
        }
        Component.onDestruction: {
            closing = true
            CloudFiles.stop()
        }

        TextField {
            id: input
            width: parent.width
            height: 40
            font.pixelSize: Styling.fonts.bar
            placeholderText: Cloud.connected.length > 0 ? "Do something, find a file in the cloud, or work something out" : "Do something, or work something out"
            Component.onCompleted: forceActiveFocus()
            onTextChanged: {
                root.moved = false
                Calculator.ask(text)
                CloudFiles.ask(text)
            }
            onAccepted: root.runCurrent(false)
            Keys.onDownPressed: root.move(1)
            Keys.onUpPressed: root.move(-1)
            Keys.onTabPressed: root.move(1)
            Keys.onBacktabPressed: root.move(-1)
            Keys.onPressed: event => {
                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && event.modifiers & Qt.ShiftModifier) {
                    root.runCurrent(true)
                    event.accepted = true
                } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                    root.move(event.key === Qt.Key_PageDown ? root.rows - 1 : 1 - root.rows)
                    event.accepted = true
                }
            }
        }

        StyledText {
            visible: root.found.length === 0
            anchors.centerIn: list
            text: Commands.problem || (CloudFiles.listing ? "Nothing found yet. The list of cloud files is being refreshed." : "Nothing found. Super+R searches apps.")
            color: Styling.colors.textMuted
            font.pixelSize: Styling.fonts.subtitle
        }

        ListView {
            id: list
            y: input.height + Styling.spacing.panel
            width: parent.width
            height: root.rows * Styling.controls.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: root.found

            delegate: Rectangle {
                id: row

                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem

                width: list.width
                height: Styling.controls.height
                radius: Styling.radii.small
                color: current ? Styling.colors.surfaceRaised : "transparent"

                // Not colour alone
                Rectangle {
                    visible: row.current
                    width: 3
                    height: 16
                    radius: 1
                    anchors.verticalCenter: parent.verticalCenter
                    color: Styling.colors.accent
                }

                IconHandler {
                    id: icon
                    x: Styling.spacing.panel
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: row.modelData.icon
                    iconWidth: 16
                    iconHeight: 16
                    iconColor: Styling.colors.textSecondary
                }

                StyledText {
                    id: name
                    anchors.left: icon.right
                    anchors.leftMargin: Styling.spacing.panel
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, row.width * 0.6)
                    elide: Text.ElideMiddle
                    textFormat: Text.PlainText
                    text: row.modelData.name
                    font.pixelSize: Styling.fonts.subtitle
                }

                StyledText {
                    anchors.left: name.right
                    anchors.leftMargin: Styling.spacing.workspace
                    anchors.right: hint.left
                    anchors.rightMargin: Styling.spacing.workspace
                    anchors.baseline: name.baseline
                    textFormat: Text.PlainText
                    text: row.modelData.group
                    color: Styling.colors.textMuted
                    font.pixelSize: Styling.fonts.small
                    elide: Text.ElideRight
                }

                StyledText {
                    id: hint
                    anchors.right: parent.right
                    anchors.rightMargin: Styling.spacing.panel
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.hint !== undefined ? row.modelData.hint : row.modelData.on === undefined ? Commands.keysOf(row.modelData) : row.modelData.on ? "On" : "Off"
                    color: row.modelData.on ? Styling.colors.textPrimary : Styling.colors.textMuted
                    font.pixelSize: Styling.fonts.small
                }

                // Only a mouse that really moves selects, not a list that opens under it
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: {
                        root.moved = true
                        list.currentIndex = row.index
                    }
                    onClicked: event => root.start(row.modelData, (event.modifiers & Qt.ShiftModifier) !== 0)
                }
            }
        }
    }
}
