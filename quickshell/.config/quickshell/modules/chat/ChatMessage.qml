import QtQuick

import qs.modules.theme

// Yours in a bubble on the right, answers across the whole width
Item {
    id: root

    required property var message // { role, text, image }
    readonly property bool mine: message.role === "user"

    height: bubble.height

    // An answer must not be able to load pictures from the internet, because that
    // could send part of the chat to someone else. Code is left alone.
    function safe(text) {
        return text.split(/(```[\s\S]*?(?:```|$)|`[^`\n]*`)/).map((part, i) =>
            i % 2 === 1 ? part : part.replace(/!\[/g, "[").replace(/</g, "&lt;")
                // Qt draws links dark blue, which is unreadable here
                .replace(/\[([^\]\n]+)\]\((https?:[^)\s]+)\)/g, `[<span style="color:${Styling.hex(Styling.colors.accent)}">$1</span>]($2)`)).join("")
    }

    Rectangle {
        id: bubble
        width: root.mine ? Math.min(root.width - 60, Math.max(body.implicitWidth, picture.visible ? 240 : 0) + 24) : root.width
        height: content.height + (root.mine ? 16 : 4)
        anchors.right: parent.right
        radius: Styling.radii.card
        color: root.mine ? Styling.colors.surfaceRaised : "transparent"

        Column {
            id: content
            x: root.mine ? 12 : 4
            y: root.mine ? 8 : 2
            width: parent.width - x * 2
            spacing: Styling.spacing.section

            Image {
                id: picture
                visible: root.message.image !== ""
                source: root.message.image || ""
                width: parent.width
                height: 140
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
            }

            TextEdit {
                id: body
                width: parent.width
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: root.mine ? TextEdit.PlainText : TextEdit.MarkdownText
                text: root.mine ? root.message.text : root.safe(root.message.text)
                color: Styling.colors.textPrimary
                selectionColor: Styling.colors.accent
                selectedTextColor: Styling.colors.accentInk
                font.family: Styling.fonts.family
                font.pixelSize: Styling.fonts.subtitle
                onLinkActivated: link => {
                    if (/^https?:\/\//.test(link)) {
                        Qt.openUrlExternally(link)
                    }
                }
            }
        }
    }
}
