import QtQuick
import Quickshell

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "News and prices"
    canReset: true
    onReset: Config.reset("news")

    Component.onCompleted: {
        Markets.found = []
        Markets.searchProblem = ""
        News.addProblem = ""
    }

    function addFeed() {
        if (address.text.trim() !== "" && !News.adding) {
            News.add(address.text.trim(), topic.text.trim() || "Other")
        }
    }

    Connections {
        target: News
        function onAdded() {
            address.clear()
            topic.clear()
        }
    }

    Group {
        title: "Prices"

        ToggleRow {
            label: "Show prices in the bar"
            description: "On the side monitors"
            value: Config.news.ticker
            onEdited: on => Config.set("news", "ticker", on)
        }

        Repeater {
            model: Markets.list

            SettingsRow {
                required property var modelData
                label: modelData.name
                description: modelData.symbol

                IconButton {
                    iconName: "trash"
                    iconWidth: 16
                    iconHeight: 16
                    toolTipText: "Remove"
                    onClicked: Markets.remove(modelData.symbol)
                }
            }
        }

        TextRow {
            visible: Markets.list.length < Markets.most
            label: "Add"
            description: "Type a company, index or currency pair and press Enter, then pick it below"
            placeholder: "Naspers or USDJPY"
            onEdited: text => Markets.search(text)
        }

        Repeater {
            model: Markets.found

            MenuItem {
                required property var modelData
                iconName: "plus"
                text: modelData.label
                onClicked: Markets.add(modelData)
            }
        }

        StyledText {
            visible: text !== ""
            text: Markets.searchProblem || Markets.problem
            color: Styling.colors.warning
        }

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Prices come from Yahoo Finance and can be 15 minutes old or more. Don't trade on them."
            color: Styling.colors.textMuted
        }
    }

    Group {
        title: "News"

        ComboRow {
            label: "Headlines on the wallpaper"
            options: [{ label: "Off", value: "" }].concat(Quickshell.screens.map(s => ({ label: s.name, value: s.name })))
            value: News.cardScreen ? News.cardScreen.name : ""
            onEdited: v => Config.set("news", "card", v)
        }

        Repeater {
            model: News.feeds

            SettingsRow {
                required property var modelData
                label: modelData.name
                description: modelData.topic + (News.broken.includes(modelData.name) ? " · did not answer last time" : "")

                IconButton {
                    iconName: "trash"
                    iconWidth: 16
                    iconHeight: 16
                    toolTipText: "Remove"
                    onClicked: News.remove(modelData.url)
                }
            }
        }
    }

    Group {
        title: "Add a feed"

        SettingsRow {
            label: "Address"
            description: "Many sites call it RSS or Atom"

            TextField {
                id: address
                width: 300
                placeholderText: "https://example.com/feed"
                onTextEdited: News.addProblem = ""
                onAccepted: root.addFeed()
            }
        }

        SettingsRow {
            label: "Topic"
            description: "The tab it appears under"

            TextField {
                id: topic
                width: 300
                placeholderText: News.topics.join(", ")
                onAccepted: root.addFeed()
            }
        }

        Item {
            width: parent.width
            height: addButton.height

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: News.addProblem
                color: Styling.colors.danger
            }

            Button {
                id: addButton
                anchors.right: parent.right
                variant: "primary"
                enabled: address.text.trim() !== "" && !News.adding
                text: News.adding ? "Checking…" : "Add"
                onClicked: root.addFeed()
            }
        }
    }
}
