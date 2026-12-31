import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    property int orientation: Qt.Horizontal

    implicitWidth: orientation === Qt.Horizontal ? parent ? parent.width : 1 : 1
    implicitHeight: orientation === Qt.Vertical ? parent ? parent.height : 1 : 1
    width: orientation === Qt.Horizontal ? implicitWidth : 1
    height: orientation === Qt.Vertical ? implicitHeight : 1
    color: Styling.colors.borderSubtle
}
