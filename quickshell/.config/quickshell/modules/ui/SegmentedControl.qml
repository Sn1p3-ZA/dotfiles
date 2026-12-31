import QtQuick
import qs.modules.theme

Item {
    id: root

    property int currentIndex: 0
    property var model: []
    signal activated(int index)

    implicitHeight: Styling.controls.height
    implicitWidth: Math.max(180, row.implicitWidth)

    Rectangle {
        anchors.fill: parent
        color: Styling.colors.surfaceCard
        radius: Styling.radii.small
        border.width: Styling.controls.borderWidth
        border.color: Styling.colors.borderSubtle
    }

    Row {
        id: row
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
            model: root.model

            delegate: Button {
                property int segIndex: index
                property var segData: modelData

                width: {
                    const count = Array.isArray(root.model) ? root.model.length : root.model
                    const n = typeof count === "number" ? count : (root.model && root.model.length ? root.model.length : 1)
                    return Math.max(implicitWidth, (root.width - 4 - Math.max(0, n - 1) * 2) / Math.max(1, n))
                }
                height: parent.height
                size: "sm"
                variant: root.currentIndex === segIndex ? "primary" : "ghost"
                text: typeof segData === "string" ? segData : (segData.label || segData.text || "")
                onClicked: {
                    root.currentIndex = segIndex
                    root.activated(segIndex)
                }
            }
        }
    }
}
