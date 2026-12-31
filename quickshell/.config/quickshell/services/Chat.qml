pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.modules.theme
import qs.services

// Talks to Claude through the signed-in Claude Code, or to any service with the
// OpenAI chat format. Sends only what is typed or attached by hand. Nothing is saved.
Singleton {
    id: root

    property var messages: []   // [{ role, text, image }]
    property string answer: ""  // the reply while it arrives
    property bool busy: false
    property string problem: ""
    property string attachedText: ""
    property string attachedImage: "" // data URL

    readonly property bool usesClaude: Config.ai.provider === "claude"
    readonly property bool ready: usesClaude || (Config.ai.url !== "" && Config.ai.model !== "")

    // What the pickers offer: a service and its model in one value
    readonly property var choices: [
        { label: "Claude Opus", value: "claude/opus" },
        { label: "Claude Sonnet", value: "claude/sonnet" },
        { label: "Claude Haiku", value: "claude/haiku" },
        { label: Config.ai.model !== "" ? "Custom: " + Config.ai.model : "Custom", value: "custom" }
    ]
    readonly property string choice: usesClaude ? "claude/" + Config.ai.claudeModel : "custom"

    property var request: null // the XMLHttpRequest or Claude process at work

    function choose(value) {
        const [provider, model] = value.split("/")
        Config.set("ai", "provider", provider)
        if (model) {
            Config.set("ai", "claudeModel", model)
        }
        problem = ""
    }

    function send(text) {
        if (busy || !ready || (text.trim() === "" && attachedText === "" && attachedImage === "")) {
            return
        }
        const full = attachedText === "" ? text.trim() : `${text.trim()}\n\nAttached text:\n${attachedText}`.trim()
        messages = messages.concat([{ role: "user", text: full, image: attachedImage }])
        attachedText = ""
        attachedImage = ""
        ask()
    }

    // Opens the chat with a question and the text it is about. While another answer is
    // coming in, the text waits as an attachment.
    function askAbout(question, text) {
        attachedText = text.trim()
        Panels.open("chat")
        send(question)
    }

    function ask() {
        problem = ""
        answer = ""
        busy = true
        if (usesClaude) {
            request = claude.createObject(root, { input: claudeInput() })
            request.running = true
        } else {
            askCustom()
        }
    }

    // One message with the whole chat in it. Claude Code would answer every earlier
    // message again if they were sent one by one.
    function claudeInput() {
        const content = []
        messages.forEach((m, i) => {
            const last = i === messages.length - 1
            const text = m.text || "What is this?"
            const intro = i === 0 && !last ? "The chat so far:\n\n" : ""
            const name = last ? (i > 0 ? "The new message to answer:\n\n" : "") : m.role === "user" ? "User: " : "Assistant: "
            if (m.image) {
                const [, type, data] = /^data:([^;]+);base64,(.*)$/.exec(m.image)
                content.push({ type: "image", source: { type: "base64", media_type: type, data: data } })
            }
            content.push({ type: "text", text: intro + name + text })
        })
        return JSON.stringify({ type: "user", message: { role: "user", content: content } }) + "\n"
    }

    // Lines of JSON from Claude Code: pieces of the answer, then one result
    function readClaude(line) {
        let event
        try {
            event = JSON.parse(line)
        } catch (error) {
            return
        }
        if (event.type === "stream_event") {
            const delta = event.event.delta
            answer += delta && delta.type === "text_delta" ? delta.text : ""
        } else if (event.type === "result") {
            if (event.is_error || event.subtype !== "success") {
                failClaude(event.result || (event.errors || []).join(" "))
            } else {
                answer = event.result || answer
                problem = answer === "" ? "Claude sent an empty answer" : ""
                finish()
            }
        }
    }

    function failClaude(text) {
        problem = /\/login/.test(text) ? "Claude is signed out. Run claude in a terminal and sign in."
            : text || "Claude stopped without an answer"
        answer = "" // so that Try again can ask the same question
        finish()
    }

    function askCustom() {
        const body = {
            model: Config.ai.model,
            stream: true,
            messages: (Config.ai.prompt !== "" ? [{ role: "system", content: Config.ai.prompt }] : []).concat(messages.map(m => ({
                role: m.role,
                content: m.image ? [{ type: "text", text: m.text || "What is this?" }, { type: "image_url", image_url: { url: m.image } }] : m.text
            })))
        }

        const http = new XMLHttpRequest()
        request = http
        http.onreadystatechange = () => {
            if (request !== http) {
                return // stopped or replaced
            }
            if (http.readyState === XMLHttpRequest.LOADING && http.status === 200) {
                answer = read(http.responseText)
            } else if (http.readyState === XMLHttpRequest.DONE) {
                if (http.status === 200) {
                    answer = read(http.responseText)
                    problem = answer === "" ? "The service sent an empty answer" : ""
                } else {
                    problem = explain(http.status, http.responseText)
                }
                finish()
            }
        }
        http.open("POST", Config.ai.url + "/chat/completions")
        http.setRequestHeader("Content-Type", "application/json")
        if (Local.aiKey !== "") {
            http.setRequestHeader("Authorization", "Bearer " + Local.aiKey)
        }
        http.send(JSON.stringify(body))
    }

    // Lines of "data: {json}", or one JSON object from services that do not stream
    function read(text) {
        let all = ""
        for (const line of text.split("\n")) {
            const data = line.replace(/^data:\s*/, "").trim()
            if (!data.startsWith("{")) {
                continue
            }
            try {
                const choice = (JSON.parse(data).choices || [])[0]
                all += choice ? (choice.delta || choice.message || {}).content || "" : ""
            } catch (error) {
                // The last line may still be arriving
            }
        }
        return all
    }

    function explain(status, text) {
        if (status === 0) {
            return "Could not reach " + Config.ai.url
        }
        if (status === 401 || status === 403) {
            return "The service refused the key. Check it in Settings."
        }
        try {
            const error = JSON.parse(text).error
            return `Error ${status}: ${error.message || error}`
        } catch (failed) {
            return "Error " + status
        }
    }

    function finish() {
        request = null
        busy = false
        if (answer !== "") {
            messages = messages.concat([{ role: "assistant", text: answer, image: "" }])
        }
        answer = ""
    }

    function stop() {
        const old = request
        request = null
        if (old && old.abort) {
            old.abort()
        }
        finish()
    }

    function retry() {
        if (!busy && messages.length > 0 && messages[messages.length - 1].role === "user") {
            ask()
        }
    }

    function clear() {
        if (busy) {
            stop()
        }
        messages = []
        problem = ""
        attachedText = ""
        attachedImage = ""
    }

    function attachClipboard() {
        clipboard.running = true
    }

    // Hides the panel while the region is chosen, then brings it back
    function attachPicture() {
        const screen = Panels.screen
        Panels.close()
        picture.screen = screen
        picture.running = true
    }

    // Claude Code without tools, settings or saved sessions, so it can only talk. Without
    // the key variables it always uses the Claude plan, never a paid key.
    readonly property var claudeEnvironment: ({ ANTHROPIC_API_KEY: null, ANTHROPIC_AUTH_TOKEN: null })

    function claudeCommand(prompt) {
        return ["sh", "-c", "command -v claude >/dev/null || exit 127; exec claude \"$@\"", "sh",
            "-p", "--model", Config.ai.claudeModel, "--system-prompt=" + prompt,
            "--safe-mode", "--tools", "", "--strict-mcp-config", "--setting-sources", "", "--disable-slash-commands",
            "--no-session-persistence"]
    }

    // One process for each question, so a stopped one cannot get in the way of the next
    Component {
        id: claude

        Process {
            id: process

            property string input

            function abort() {
                running = false
            }

            command: root.claudeCommand(Config.ai.prompt || "You are a helpful assistant.").concat([
                "--input-format", "stream-json", "--output-format", "stream-json", "--verbose", "--include-partial-messages"])
            workingDirectory: Quickshell.env("XDG_RUNTIME_DIR")
            environment: root.claudeEnvironment
            stdinEnabled: true
            onStarted: {
                write(input)
                stdinEnabled = false // closes it, so Claude ends after the answer
            }
            stdout: SplitParser {
                onRead: line => {
                    if (root.request === process) {
                        root.readClaude(line)
                    }
                }
            }
            stderr: StdioCollector {
                id: errors
            }
            onExited: code => {
                if (root.request === process) {
                    root.failClaude(code === 127 ? "Claude Code is not installed" : errors.text.trim().split("\n").pop())
                }
                destroy()
            }
        }
    }

    Process {
        id: clipboard
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.attachedText = text.slice(0, 50000)
                root.problem = text === "" ? "There is no text on the clipboard" : ""
            }
        }
    }

    Process {
        id: picture

        property var screen: null

        command: ["sh", "-c", "sleep 0.3; area=$(slurp -b 00000066 -c \"$0\") || exit 0; sleep 0.1; grim -t jpeg -q 85 -g \"$area\" - | base64 -w0", Styling.hex(Styling.colors.accent) + "ff"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    root.attachedImage = "data:image/jpeg;base64," + text.trim()
                }
                Panels.open("chat", picture.screen)
            }
        }
    }
}
