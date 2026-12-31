import QtQuick
import qs.modules.theme

Column {
    id: root

    property string label: ""
    property string helperText: ""
    property string errorText: ""
    property string value: ""
    property string placeholderText: ""
    property bool enabled: true
    property alias field: input

    signal valueEdited(string value)

    width: parent ? parent.width : implicitWidth
    spacing: Styling.spacing.tight

    onValueChanged: {
        if (!input.activeFocus && input.text !== root.value) {
            input.text = root.value
        }
    }

    Label {
        visible: root.label !== ""
        variant: "muted"
        text: root.label
        width: parent.width
    }

    TextField {
        id: input
        width: parent.width
        enabled: root.enabled
        placeholderText: root.placeholderText
        error: root.errorText !== ""
        Component.onCompleted: text = root.value
        onValueEdited: function(next) {
            root.valueEdited(next)
        }
    }

    StyledText {
        visible: root.errorText !== "" || root.helperText !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.errorText !== "" ? root.errorText : root.helperText
        color: root.errorText !== "" ? Styling.colors.error : Styling.colors.textMuted
        font.pixelSize: Styling.fonts.small
    }
}
