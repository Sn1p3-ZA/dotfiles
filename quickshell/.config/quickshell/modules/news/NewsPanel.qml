import QtQuick
import Quickshell

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// All headlines, by topic. Up and Down choose, Enter opens, Left and Right change the topic.
PanelSurface {
    name: "news"
    side: "right"
    panelWidth: 480
    fillHeight: true

    content: Item {
        id: root

        readonly property var topics: [""].concat(News.topics)
        property int topic: 0

        Component.onCompleted: News.refresh(false)

        function choose(index) {
            topic = Math.max(0, Math.min(topics.length - 1, index))
            list.currentIndex = 0
            list.positionViewAtBeginning()
        }

        Column {
            id: head
            width: parent.width
            spacing: Styling.spacing.section

            Item {
                width: parent.width
                height: Styling.controls.height

                StyledText {
                    x: Styling.spacing.tight
                    anchors.verticalCenter: parent.verticalCenter
                    text: "News"
                    font.pixelSize: Styling.fonts.bar
                    font.bold: true
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    IconButton {
                        iconName: "refresh-cw"
                        iconWidth: 16
                        iconHeight: 16
                        enabled: !News.busy
                        toolTipText: "Refresh"
                        onClicked: News.refresh(true)
                    }

                    IconButton {
                        iconName: "settings"
                        iconWidth: 16
                        iconHeight: 16
                        toolTipText: "Choose feeds"
                        onClicked: Panels.openSettings("news")
                    }
                }
            }

            SegmentedControl {
                visible: News.topics.length > 1
                width: parent.width
                model: root.topics.map(t => t || "All")
                Binding on currentIndex {
                    value: root.topic
                }
                onActivated: index => {
                    root.choose(index)
                    list.forceActiveFocus()
                }
            }

            StyledText {
                visible: text !== ""
                width: parent.width
                wrapMode: Text.Wrap
                text: News.problem !== "" ? News.problem
                    : News.broken.length > 0 ? `No answer from ${News.broken.join(", ")}` : ""
                color: Styling.colors.warning
            }
        }

        StyledText {
            visible: list.count === 0
            anchors.centerIn: list
            text: News.busy ? "Getting the news…" : News.feeds.length === 0 ? "No feeds yet. Add some in Settings." : "Nothing here"
            color: Styling.colors.textMuted
            font.pixelSize: Styling.fonts.subtitle
        }

        ListView {
            id: list
            anchors.top: head.bottom
            anchors.topMargin: Styling.spacing.panel
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            focus: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: ScriptModel {
                values: News.find(root.topics[root.topic] || "")
                objectProp: "link"
            }

            Keys.onLeftPressed: root.choose(root.topic - 1)
            Keys.onRightPressed: root.choose(root.topic + 1)
            Keys.onReturnPressed: {
                if (currentItem) {
                    News.open(currentItem.item)
                    Panels.close()
                }
            }

            delegate: Headline {
                required property var modelData
                required property int index
                width: list.width
                item: modelData
                current: ListView.isCurrentItem
                onOpened: Panels.close()
            }
        }
    }
}
