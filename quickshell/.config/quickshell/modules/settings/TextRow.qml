import QtQuick

import qs.modules.ui

// Applies on Enter or when leaving the field. "check" returns false to refuse.
SettingsRow {
    id: root

    property string value: ""
    property string placeholder: ""
    property int controlWidth: 200
    property bool secret: false
    property var check: text => true

    signal edited(string value)

    TextField {
        id: field

        width: root.controlWidth
        placeholderText: root.placeholder
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        onValueEdited: error = false
        onEditingFinished: {
            const wanted = text.trim()
            if (wanted === root.value) {
                error = false
            } else if (root.check(wanted)) {
                error = false
                root.edited(wanted)
            } else {
                error = true
            }
        }

        Binding on text {
            when: !field.activeFocus && !field.error
            value: root.value
        }
    }
}
