import qs.modules.ui

// options: [{ label, value }]
SettingsRow {
    id: root

    property var options: []
    property var value
    property int controlWidth: 200

    signal edited(var value)

    ComboBox {
        width: root.controlWidth
        model: root.options
        textRole: "label"
        currentIndex: root.options.findIndex(o => o.value === root.value)
        onActivated: index => root.edited(root.options[index].value)
    }
}
