import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property var facts: []

    title: "About"
    Component.onCompleted: Health.check()

    Process {
        running: true
        command: ["sh", "-c", `
            echo "System|$(. /etc/os-release; echo "$PRETTY_NAME")"
            echo "Kernel|$(uname -r)"
            echo "Processor|$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -n1)"
            echo "Graphics|$(lspci 2>/dev/null | grep -E 'VGA|3D' | sed 's/.*: //' | paste -sd '\n' | head -n1)"
            echo "Memory|$(awk '/MemTotal/{printf "%.0f GB", $2/1048576}' /proc/meminfo)"
            echo "Hyprland|$(hyprctl version -j | jq -r .version)"
            echo "Quickshell|$(quickshell --version | head -n1)"
            echo "Running since|$(uptime -s)"`]
        stdout: StdioCollector {
            onStreamFinished: root.facts = text.split("\n").filter(l => l.includes("|")).map(l => ({ name: l.split("|")[0], value: l.split("|").slice(1).join("|") }))
        }
    }

    Group {
        Repeater {
            model: root.facts

            Item {
                id: fact

                required property var modelData

                width: parent.width
                height: value.height

                StyledText {
                    text: fact.modelData.name
                    color: Styling.colors.textMuted
                }

                StyledText {
                    id: value
                    x: 130
                    width: parent.width - x
                    wrapMode: Text.WordWrap
                    text: fact.modelData.value
                }
            }
        }
    }

    Group {
        visible: Health.problems.length > 0
        title: "Needs attention"

        Repeater {
            model: Health.problems

            SettingsRow {
                id: problem

                required property var modelData

                label: Health.actions[modelData.kind].title
                description: modelData.text

                Button {
                    text: Health.actions[problem.modelData.kind].label
                    onClicked: Health.fix(problem.modelData.kind)
                }
            }
        }
    }

    Group {
        title: "Updates"

        SettingsRow {
            label: Updates.checking ? "Checking…" : Updates.problem !== "" ? Updates.problem : !Updates.checked ? "Not checked yet" : Updates.count === 0 ? "Everything is up to date" : `${Updates.count} updates`
            description: Updates.names.slice(0, 8).join(", ") + (Updates.count > 8 ? " and more" : "")

            Row {
                spacing: Styling.spacing.workspace

                Button {
                    enabled: !Updates.checking
                    text: "Check"
                    onClicked: Updates.check()
                }

                Button {
                    visible: Updates.count > 0
                    variant: "primary"
                    text: "Update"
                    onClicked: Updates.install()
                }
            }
        }
    }

    Group {
        visible: Updates.news.length > 0 || Updates.newsProblem !== ""
        title: "Arch news"

        StyledText {
            visible: Updates.newsProblem !== ""
            text: Updates.newsProblem
            color: Styling.colors.danger
        }

        Repeater {
            model: Updates.news

            SettingsRow {
                id: item

                required property var modelData

                label: modelData.title
                description: [
                    Qt.formatDate(new Date(modelData.time * 1000), "d MMMM"),
                    modelData.byHand ? "may need a step by hand" : "",
                    modelData.packages.length > 0 ? "you have " + modelData.packages.join(", ") : ""
                ].filter(t => t).join(" · ")

                Button {
                    text: "Read"
                    onClicked: Quickshell.execDetached(["xdg-open", item.modelData.url])
                }
            }
        }

        Button {
            visible: Updates.news.length > 0
            text: "Mark as read"
            onClicked: Updates.newsRead()
        }
    }

    Row {
        spacing: Styling.spacing.workspace

        Button {
            text: "Check the desktop"
            onClicked: Health.runInTerminal("desktop-doctor")
        }

        Button {
            text: "Shell log"
            onClicked: Quickshell.execDetached([Config.apps.terminal, "sh", "-c", "qs log | tail -n 200 | less -R +G"])
        }

        Button {
            text: "System log"
            onClicked: Quickshell.execDetached([Config.apps.terminal, "journalctl", "-b", "-e"])
        }

        Button {
            text: "Open the config folder"
            onClicked: Apps.openFolder(Quickshell.shellPath("."))
        }
    }
}
