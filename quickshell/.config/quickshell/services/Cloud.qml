pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Cloud storage accounts, through rclone. scripts/cloud.py does the work, and each
// connected account is a folder in ~/Cloud.
Singleton {
    id: root

    property var all: []            // see account() in cloud.py
    property var library: []        // folders of several accounts together, see combined() in cloud.py
    readonly property var libraryKinds: ["Documents", "Pictures"]
    property var space: ({})        // name to { used, total, problem }; -1 when unknown
    property bool available: false  // rclone is installed
    property string problem: ""
    property string busy: ""        // the action being done, as "action name"

    readonly property var connected: all.filter(a => a.state === "on")
    readonly property var broken: all.filter(a => a.state === "problem")
    readonly property int waiting: all.reduce((sum, a) => sum + a.waiting, 0)

    // What can be added, and what has to be filled in for it
    readonly property var kinds: [
        {
            value: "drive", label: "Google Drive", name: "google", browser: true,
            help: "Google asks for a client ID of your own, once. rclone's guide shows how to make one. Publish the app there, or Google signs you out every week.",
            link: "https://rclone.org/drive/#making-your-own-client-id",
            fields: [{ key: "client_id", label: "Client ID" }, { key: "client_secret", label: "Client secret", secret: true }]
        },
        { value: "onedrive", label: "OneDrive", name: "onedrive", browser: true, help: "Personal, or from work or school. For a SharePoint site use Other providers.", fields: [] },
        { value: "dropbox", label: "Dropbox", name: "dropbox", browser: true, fields: [] },
        {
            value: "nextcloud", label: "Nextcloud", name: "nextcloud",
            help: "Make an app password in Nextcloud, under Settings > Security.",
            fields: [{ key: "url", label: "Address", hint: "cloud.example.com" }, { key: "user", label: "User name" }, { key: "pass", label: "App password", secret: true }]
        },
        {
            value: "webdav", label: "WebDAV", name: "webdav",
            fields: [{ key: "url", label: "Address", hint: "https://example.com/dav" }, { key: "user", label: "User name" }, { key: "pass", label: "Password", secret: true }]
        },
        {
            value: "sftp", label: "SFTP (your own server)", name: "server",
            help: "Fill in a key file or a password. The key file cannot have a passphrase.",
            fields: [{ key: "host", label: "Server", hint: "server.example.com" }, { key: "port", label: "Port", hint: "22" }, { key: "user", label: "User name" },
                { key: "key_file", label: "Key file", hint: "~/.ssh/id_ed25519" }, { key: "pass", label: "Password", secret: true }]
        },
        {
            value: "s3", label: "S3, R2, B2 or MinIO", name: "s3",
            help: "Leave the endpoint empty for Amazon. The key must be allowed to list buckets.",
            fields: [{ key: "endpoint", label: "Endpoint", hint: "s3.example.com" }, { key: "region", label: "Region", hint: "Optional" },
                { key: "access_key_id", label: "Access key" }, { key: "secret_access_key", label: "Secret key", secret: true }]
        }
    ]

    readonly property var typeNames: ({
        drive: "Google Drive", onedrive: "OneDrive", dropbox: "Dropbox", webdav: "WebDAV", sftp: "SFTP", s3: "S3", b2: "Backblaze B2", box: "Box",
        pcloud: "pCloud", filen: "Filen", smb: "Windows share", mega: "Mega", koofr: "Koofr", jottacloud: "Jottacloud", protondrive: "Proton Drive", iclouddrive: "iCloud Drive"
    })

    signal added

    function size(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        const step = bytes < 1 ? 0 : Math.min(units.length - 1, Math.floor(Math.log(bytes) / Math.log(1000)))
        const number = bytes / Math.pow(1000, step)
        return (number < 10 && step > 0 ? number.toFixed(1) : Math.round(number)) + " " + units[step]
    }

    function statusOf(account) {
        if (account.state === "problem") {
            return account.problem
        }
        if (account.state === "connecting") {
            return "Connecting…"
        }
        const parts = [account.state === "on" ? "Connected" : "Not connected"]
        if (account.waiting > 0) {
            parts.push(account.waiting + " to upload")
        }
        const room = space[account.name]
        if (room && room.problem !== "") {
            parts.push(room.problem)
        } else if (room && room.used >= 0) {
            parts.push(size(room.used) + (room.total > 0 ? " of " + size(room.total) : "") + " used")
        }
        return parts.join(" · ")
    }

    function refresh() {
        reader.running = true
    }

    // Asks every provider, so only when a page shows it
    function askSpace() {
        measure.running = true
    }

    function run(action, account) {
        start([action, account.name])
    }

    function add(name, kind, fields) {
        start(["add", name], JSON.stringify({ name: name, kind: kind, fields: fields }) + "\n")
    }

    // action is add, home or remove. The first folder is the home of new files
    function changeLibrary(action, kind, account, folder) {
        start(["library", action, kind, account, folder])
    }

    // An account without a name is this computer
    function placeName(account) {
        return account === "" ? "This computer" : account
    }

    function libraryStatus(item) {
        const off = item.folders.filter(f => !f.on).map(f => f.account)
        if (!item.on) {
            return "Not available"
        }
        return off.length > 0 ? "Without " + off.join(", ") + ", which is not connected" : item.folders.map(f => placeName(f.account)).filter((n, i, all) => all.indexOf(n) === i).join(", ")
    }

    // input is for what must not be in the list of processes
    function start(args, input) {
        if (busy !== "") {
            return
        }
        problem = ""
        busy = args.join(" ")
        worker.input = input || ""
        worker.command = [Quickshell.shellPath("scripts/cloud.py")].concat(args)
        worker.running = true
    }

    // Ends a sign-in that is waiting for the browser
    function cancel() {
        worker.signal(15)
    }

    function open(account) {
        if (account.state === "on") {
            Apps.openFolder(account.folder)
        } else {
            start(["connect", account.name])
            worker.folder = account.folder
        }
    }

    function setup() {
        Quickshell.execDetached([Config.apps.terminal, Quickshell.shellPath("scripts/cloud.py"), "setup"])
    }

    Component.onCompleted: refresh()

    // Uploads and lost connections. Only looks at this machine
    Timer {
        interval: root.waiting > 0 ? 5000 : 30000
        repeat: true
        running: root.all.length > 0
        onTriggered: root.refresh()
    }

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/cloud.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "") {
                    return // it failed; keep what was known
                }
                const answer = JSON.parse(text)
                const found = answer ? answer.accounts : null
                const library = answer ? answer.library : []
                root.available = found !== null
                if (JSON.stringify(library) !== JSON.stringify(root.library)) {
                    root.library = library
                }
                // The same list again would redraw the page every time
                if (JSON.stringify(found || []) !== JSON.stringify(root.all)) {
                    root.all = found || []
                }
            }
        }
    }

    Process {
        id: measure
        command: [Quickshell.shellPath("scripts/cloud.py"), "space"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    root.space = JSON.parse(text)
                }
            }
        }
    }

    Process {
        id: worker

        property string input: ""
        property string folder: "" // to open when it is done

        stdinEnabled: true
        onStarted: {
            if (input !== "") {
                write(input)
                input = ""
            }
        }
        stderr: StdioCollector {
            id: errors
            waitForEnd: true
        }
        onExited: code => {
            const action = root.busy.split(" ")[0]
            root.busy = ""
            if (code !== 0) {
                root.problem = errors.text.trim().split("\n").pop() || "That did not work"
            } else {
                if (action === "add") {
                    root.added()
                }
                if (folder !== "") {
                    Apps.openFolder(folder)
                }
                root.askSpace()
            }
            folder = ""
            root.refresh()
        }
    }
}
