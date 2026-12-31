import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.ComboBox {
    id: root

    // Do not redeclare valueRole/value — FINAL on Qt 6 ComboBox.
    // Use Controls valueRole + currentValue; Waves bind API = selectedValue.
    property var selectedValue: undefined
    signal selectedValueEdited(var value)

    implicitHeight: Styling.controls.height
    leftPadding: Styling.controls.paddingHorizontal
    rightPadding: Styling.controls.paddingHorizontal + 20
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption

    function roleValueAt(index) {
        if (index < 0 || !model) {
            return undefined
        }
        const role = valueRole
        if (!role || role === "") {
            if (typeof model.get === "function") {
                const row = model.get(index)
                return row && row.label !== undefined ? row.label : row
            }
            if (Array.isArray(model)) {
                return model[index]
            }
            return undefined
        }
        if (typeof model.get === "function") {
            return model.get(index)[role]
        }
        if (Array.isArray(model)) {
            const row = model[index]
            return row && row[role] !== undefined ? row[role] : row
        }
        return undefined
    }

    function findIndexOfValue(target) {
        if (typeof indexOfValue === "function") {
            const builtIn = indexOfValue(target)
            if (builtIn >= 0) {
                return builtIn
            }
        }
        if (!model) {
            return -1
        }
        const count = typeof model.count === "number" ? model.count : (Array.isArray(model) ? model.length : 0)
        for (let i = 0; i < count; i++) {
            if (roleValueAt(i) === target) {
                return i
            }
        }
        return -1
    }

    onSelectedValueChanged: {
        if (!valueRole || valueRole === "") {
            return
        }
        const idx = findIndexOfValue(selectedValue)
        if (idx >= 0 && idx !== currentIndex) {
            currentIndex = idx
        }
    }

    onActivated: {
        const next = (valueRole && valueRole !== "") ? currentValue : currentIndex
        selectedValueEdited(next)
    }

    contentItem: StyledText {
        text: root.displayText || "Choose…"
        font: root.font
        color: root.enabled ? Styling.colors.textPrimary : Styling.colors.textDisabled
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: 0
        rightPadding: 0
    }

    indicator: IconHandler {
        x: root.width - width - Styling.spacing.workspace
        y: (root.height - height) / 2
        iconName: "chevron-down"
        iconWidth: 16
        iconHeight: 16
        iconColor: Styling.colors.textMuted
    }

    background: Rectangle {
        implicitHeight: Styling.controls.height
        color: Styling.colors.surfaceCard
        radius: Styling.radii.small
        border.width: Styling.controls.borderWidth
        border.color: root.activeFocus ? Styling.colors.borderStrong : Styling.colors.borderSubtle
    }

    popup: Controls.Popup {
        y: root.height + 2
        width: root.width
        padding: Styling.spacing.tight
        implicitHeight: Math.min(listView.contentHeight + topPadding + bottomPadding, 240)

        contentItem: ListView {
            id: listView
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
        }

        background: Rectangle {
            color: Styling.colors.surfaceCard
            radius: Styling.radii.small
            border.color: Styling.colors.borderSubtle
            border.width: Styling.controls.borderWidth
        }
    }

    // Must be a button, or a click would not select it
    delegate: Controls.ItemDelegate {
        id: option

        required property var modelData
        required property int index

        width: root.width - Styling.spacing.tight * 2
        height: Styling.controls.height
        highlighted: root.highlightedIndex === index
        text: root.textRole ? modelData[root.textRole] : modelData

        contentItem: StyledText {
            text: option.text
            font: root.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            radius: Styling.radii.small
            color: option.highlighted ? Styling.colors.hoverHighlight : "transparent"
        }
    }
}
