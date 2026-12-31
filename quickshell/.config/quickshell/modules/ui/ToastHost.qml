import QtQuick

import qs.modules.theme

Item {
    id: root

    anchors.fill: parent
    z: 1000

    readonly property color severityColor: Styling.severityColor(ToastBus.severity === "error" ? "danger" : ToastBus.severity)

    Rectangle {
        visible: ToastBus.message !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: Math.min(parent.width - 32, Math.max(200, toastRow.implicitWidth + 32))
        height: toastRow.implicitHeight + 20
        radius: Styling.radii.card
        color: Styling.colors.surfaceCard
        border.color: root.severityColor
        border.width: 1

        Row {
            id: toastRow
            anchors.centerIn: parent
            spacing: Styling.spacing.section

            StyledText {
                width: Math.min(root.width - 80, implicitWidth)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: ToastBus.message
                color: Styling.colors.textPrimary
                font.pixelSize: Styling.fonts.subtitle
                anchors.verticalCenter: parent.verticalCenter
            }

            Button {
                visible: ToastBus.actionLabel !== ""
                size: "sm"
                variant: "ghost"
                text: ToastBus.actionLabel
                onClicked: ToastBus.triggerAction()
            }

            IconButton {
                iconName: "x"
                iconWidth: 16
                iconHeight: 16
                onClicked: ToastBus.clear()
            }
        }
    }

    Timer {
        id: dismissTimer
        interval: 4000
        onTriggered: ToastBus.clear()
    }

    Connections {
        target: ToastBus
        function onMessageChanged() {
            if (ToastBus.message !== "") {
                dismissTimer.restart()
            }
        }
    }
}
