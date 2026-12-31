import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// One shortcut that can be changed, turned off or put back. When its new keys are taken,
// it asks first.
Column {
    id: root

    property string label: ""
    property string shortcutId: "" // what Shortcuts.user() must leave out
    property string keys: ""
    property bool changed: false
    property bool removable: true
    property bool fixed: false
    property string placeholder: "None"

    property string wanted: ""
    property var taken: null

    signal picked(string keys)
    signal removed
    signal restored

    width: parent ? parent.width : 0
    spacing: Styling.spacing.section

    SettingsRow {
        label: root.label

        StyledText {
            visible: root.fixed
            anchors.verticalCenter: parent.verticalCenter
            text: Shortcuts.pretty(root.keys)
            color: Styling.colors.textMuted
        }

        IconButton {
            visible: root.changed
            iconName: "rotate-cw"
            iconWidth: 14
            iconHeight: 14
            toolTipText: "Back to " + Shortcuts.pretty(root.shortcutId)
            onClicked: {
                root.taken = null
                const other = Shortcuts.user(root.shortcutId, root.shortcutId)
                if (other) {
                    root.wanted = root.shortcutId
                    root.taken = other
                } else {
                    root.restored()
                }
            }
        }

        KeyButton {
            visible: !root.fixed
            anchors.verticalCenter: parent.verticalCenter
            keys: root.keys
            placeholder: root.placeholder
            onPicked: keys => {
                root.taken = Shortcuts.user(keys, root.shortcutId)
                root.wanted = keys
                if (!root.taken) {
                    root.picked(keys)
                }
            }
        }

        IconButton {
            visible: !root.fixed && root.removable && root.keys !== ""
            iconName: "x"
            iconWidth: 14
            iconHeight: 14
            toolTipText: "Remove"
            onClicked: root.removed()
        }
    }

    Item {
        visible: root.taken !== null
        width: parent.width
        height: Styling.controls.heightSmall

        StyledText {
            anchors.left: parent.left
            anchors.right: answers.left
            anchors.rightMargin: Styling.spacing.panel
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: root.taken ? `${Shortcuts.pretty(root.wanted)} belongs to ${root.taken.name}` : ""
            color: Styling.colors.warning
        }

        Row {
            id: answers
            anchors.right: parent.right
            spacing: Styling.spacing.section

            Button {
                visible: !!root.taken && !root.taken.fixed
                size: "sm"
                text: "Take it over"
                onClicked: {
                    const keys = root.wanted
                    root.taken = null
                    Shortcuts.free(keys, root.shortcutId)
                    root.picked(keys)
                }
            }

            Button {
                size: "sm"
                variant: "ghost"
                text: "Never mind"
                onClicked: root.taken = null
            }
        }
    }
}
