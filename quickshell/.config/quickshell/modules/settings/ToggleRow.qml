import qs.modules.ui

SettingsRow {
    id: root

    property bool value: false

    signal edited(bool value)

    Switch {
        checked: root.value
        onCheckedEdited: on => root.edited(on)
    }
}
