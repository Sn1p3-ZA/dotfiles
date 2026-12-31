pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Sums, units and currencies for the command menu, worked out by qalc. Exchange rates
// are downloaded by qalc, at most once a day and only after a conversion.
Singleton {
    id: root

    property string question: ""  // as typed
    property string answer: ""    // belongs to question, or empty

    readonly property var degrees: ({ c: "celsius", f: "fahrenheit", k: "kelvin" })

    // What to give qalc, or "" when this is not a sum. A leading = always is one.
    function sumIn(text) {
        let sum = text.trim().replace(/×/g, "*").replace(/÷/g, "/").replace(/(\d),(?=\d{3}(?!\d))/g, "$1")
        const forced = sum.startsWith("=")
        sum = sum.replace(/^=\s*/, "")
        // qalc reads "in" as inches and "% of" as a remainder
        sum = sum.replace(/^(.*\d.*?)\s+(?:in|as)\s+(\S.*)$/i, "$1 to $2").replace(/%\s*of\s+/gi, "% * ")
        const heat = /^(-?[\d.,]+)\s*°?([cfk])\s+to\s+°?([cfk])$/i.exec(sum)
        if (heat) {
            return `${heat[1]} ${degrees[heat[2].toLowerCase()]} to ${degrees[heat[3].toLowerCase()]}`
        }
        // Without the minus, 10 km to miles gives miles, yards and inches
        sum = sum.replace(/\s+to\s+(?!(?:hex|bin|oct|dec|fraction|base|roman)\b)([a-z])/i, " to -$1")
        if (forced) {
            return sum
        }
        const plain = /^[-+(.\d][\d\s.,+*\/^()%!-]*$/.test(sum) && /\d\s*[-+*\/^%!]/.test(sum)
        const named = /^(sqrt|cbrt|sin|cos|tan|log|ln|abs|round)\s*\(.*\)/i.test(sum) || (/\bpi\b/i.test(sum) && /\d/.test(sum))
        const converts = /^-?[\d.,]+\s*\S*\s+to\s+\S+/i.test(sum)
        return (plain || named || converts) && !/[-+*\/^(]$/.test(sum) ? sum : ""
    }

    function ask(text) {
        question = text
        answer = ""
        const sum = sumIn(text)
        if (sum === "") {
            delay.stop()
        } else {
            delay.sum = sum
            delay.restart()
        }
    }

    Timer {
        id: delay
        property string sum: ""
        interval: 60
        onTriggered: {
            worker.createObject(root, { asked: root.question, sum: sum }).running = true
        }
    }

    Component {
        id: worker

        Process {
            id: process

            property string asked
            property string sum

            // The time limit is for sums such as 9^9^9
            command: ["timeout", "3", "qalc", "-t", "-m", "2000", "--", sum]
            stdout: StdioCollector {
                onStreamFinished: {
                    const result = text.trim().split("\n").pop()
                    if (root.question === process.asked && /\d/.test(result) && !/[\^\[]| \/ /.test(result) && !/^(error|warning)/im.test(text)) {
                        root.answer = result
                        if (/[A-Z]{3}|[$€£¥]/.test(result)) {
                            rates.running = true
                        }
                    }
                }
            }
            onExited: destroy()
        }
    }

    Process {
        id: rates
        command: ["sh", "-c", 'f="${XDG_DATA_HOME:-$HOME/.local/share}/qalculate/rates.json"; [ -n "$(find "$f" -mtime -1 2>/dev/null)" ] || { timeout 20 qalc -t -e 1 >/dev/null 2>&1 && echo new; }']
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "new" && root.answer !== "") {
                    root.ask(root.question)
                }
            }
        }
    }
}
