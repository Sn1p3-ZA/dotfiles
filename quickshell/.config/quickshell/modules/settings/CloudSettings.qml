import QtQuick

import qs.modules.system
import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "Cloud storage"
    description: "Connected accounts are folders in ~/Cloud, now and after every login. Files download when you open them"

    property var kind: Cloud.kinds[0]
    property var filled: ({})
    readonly property var places: Cloud.connected.map(a => ({ label: a.name, value: a.name })).concat([{ label: "This computer", value: "" }])
    readonly property bool adding: Cloud.busy.startsWith("add ")

    function choose(value) {
        kind = Cloud.kinds.find(k => k.value === value)
        filled = {}
        name.text = kind.name
        Cloud.problem = ""
    }

    function add() {
        if (Cloud.busy === "" && name.text.trim() !== "") {
            Cloud.add(name.text.trim(), kind.value, filled)
        }
    }

    Component.onCompleted: choose("drive")

    Connections {
        target: Cloud
        function onAdded() {
            // A new object for kind empties the fields, passwords included
            root.kind = Object.assign({}, root.kind)
            root.filled = {}
        }
    }

    CloudPage {
        width: parent.width
    }

    Repeater {
        model: Cloud.libraryKinds

        Group {
            id: together

            required property string modelData
            readonly property var item: Cloud.library.find(l => l.kind === modelData)
            property var account: null // whose folder is being added; "" is this computer
            readonly property string chosen: root.places.some(a => a.value === account) ? account : root.places[0].value

            function add() {
                if (Cloud.busy === "" && folder.text.trim() !== "") {
                    Cloud.changeLibrary("add", modelData, chosen, folder.text.trim())
                }
            }

            title: modelData + " everywhere"
            visible: Cloud.available && Cloud.all.length > 0

            SettingsRow {
                label: "~/Cloud/" + together.modelData
                description: together.item ? Cloud.libraryStatus(together.item) : "Shows the " + together.modelData.toLowerCase() + " of all accounts and this computer in one folder. Every file stays where it is"

                Button {
                    visible: !!together.item
                    enabled: !!together.item && together.item.on
                    text: "Open"
                    onClicked: Apps.openFolder(together.item.path)
                }
            }

            Repeater {
                model: together.item ? together.item.folders : []

                SettingsRow {
                    id: part

                    required property var modelData
                    required property int index

                    label: Cloud.placeName(modelData.account) + "  ·  " + modelData.folder
                    description: (index === 0 ? "New files go here" : "") + (index === 0 && !modelData.on ? " · " : "") + (modelData.on ? "" : "Not connected")

                    Row {
                        spacing: Styling.spacing.section

                        Button {
                            visible: part.index > 0
                            size: "sm"
                            enabled: Cloud.busy === ""
                            text: "Put new files here"
                            onClicked: Cloud.changeLibrary("home", together.modelData, part.modelData.account, part.modelData.folder)
                        }

                        Button {
                            size: "sm"
                            variant: "ghost"
                            enabled: Cloud.busy === ""
                            text: "Leave out"
                            onClicked: Cloud.changeLibrary("remove", together.modelData, part.modelData.account, part.modelData.folder)
                        }
                    }
                }
            }

            SettingsRow {
                label: "Add a folder"
                description: "In an account or on this computer"

                Row {
                    spacing: Styling.spacing.section

                    ComboBox {
                        width: 150
                        model: root.places
                        textRole: "label"
                        currentIndex: root.places.findIndex(a => a.value === together.chosen)
                        onActivated: index => together.account = root.places[index].value
                    }

                    TextField {
                        id: folder
                        width: 180
                        text: together.modelData
                        onAccepted: together.add()
                    }

                    Button {
                        enabled: Cloud.busy === ""
                        text: "Add"
                        onClicked: together.add()
                    }
                }
            }
        }
    }

    Group {
        title: "Add an account"
        visible: Cloud.available

        ComboRow {
            label: "Provider"
            controlWidth: 300
            options: Cloud.kinds
            value: root.kind.value
            onEdited: v => root.choose(v)
        }

        SettingsRow {
            label: "Name"
            description: "Also the name of its folder"

            TextField {
                id: name
                width: 300
                onAccepted: root.add()
            }
        }

        Repeater {
            model: root.kind.fields

            SettingsRow {
                id: field

                required property var modelData

                label: modelData.label

                TextField {
                    width: 300
                    placeholderText: field.modelData.hint || ""
                    echoMode: field.modelData.secret ? TextInput.Password : TextInput.Normal
                    onTextEdited: root.filled[field.modelData.key] = text
                    onAccepted: root.add()
                }
            }
        }

        StyledText {
            visible: text !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.adding && root.kind.browser ? "Finish signing in in your browser. This waits for 5 minutes." : root.kind.help || ""
            color: Styling.colors.textMuted
        }

        Row {
            anchors.right: parent.right
            spacing: Styling.spacing.section

            Button {
                visible: !!root.kind.link && !root.adding
                variant: "ghost"
                text: "Open the guide"
                onClicked: Qt.openUrlExternally(root.kind.link)
            }

            Button {
                visible: root.adding
                variant: "ghost"
                text: "Cancel"
                onClicked: Cloud.cancel()
            }

            Button {
                variant: "primary"
                enabled: Cloud.busy === ""
                text: root.adding ? "Working…" : root.kind.browser ? "Sign in" : "Add"
                onClicked: root.add()
            }
        }
    }

    Group {
        visible: Cloud.available

        SettingsRow {
            label: "Other providers"
            description: "Box, pCloud, Proton Drive and many more. rclone asks its questions in a terminal; connect the account here afterwards"

            Button {
                text: "Set up"
                onClicked: Cloud.setup()
            }
        }
    }
}
