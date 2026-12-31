pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// Currencies, shares and indexes for the ticker, from Yahoo Finance. It needs no key, but
// it isn't an official service, so it may stop working one day. Prices can be 15 minutes old.
Singleton {
    id: root

    readonly property int most: 20 // Yahoo answers for no more at once
    readonly property var list: Array.from(Config.news.prices).slice(0, most) // [{ symbol, name }]

    property var quotes: ({}) // symbol to { price, change }; change is in percent
    property string problem: ""
    property date fetched: new Date(0)
    readonly property bool old: Time.now.getTime() - fetched.getTime() > 60 * 60000

    // Johannesburg quotes shares in cents
    function inRand(symbol) {
        return /^[^^].*\.JO$/.test(symbol)
    }

    function price(symbol) {
        const quote = quotes[symbol]
        if (!quote) {
            return "–"
        }
        const value = quote.price
        const decimals = value >= 10000 ? 0 : value >= 10 ? 2 : 4
        return (inRand(symbol) ? "R" : "") + value.toLocaleString(Qt.locale("en_US"), "f", decimals)
    }

    function change(symbol) {
        const quote = quotes[symbol]
        if (!quote) {
            return ""
        }
        const text = Math.abs(quote.change).toFixed(2)
        return text === "0.00" ? "0.00%" : (quote.change > 0 ? "+" : "−") + text + "%"
    }

    function direction(symbol) {
        const text = change(symbol)
        return text.startsWith("+") ? 1 : text.startsWith("−") ? -1 : 0
    }

    function open(symbol) {
        Quickshell.execDetached(["xdg-open", "https://finance.yahoo.com/quote/" + encodeURIComponent(symbol)])
    }

    // Without a browser's name Yahoo refuses to answer
    function ask(url) {
        return ["curl", "-sfgL", "--max-time", "20", "--proto", "=https", "-A", "Mozilla/5.0", url]
    }

    function refresh() {
        if (reader.running || list.length === 0) {
            return
        }
        reader.command = ask("https://query1.finance.yahoo.com/v8/finance/spark?range=1d&interval=1d&symbols="
            + list.map(p => encodeURIComponent(p.symbol)).join(","))
        reader.running = true
    }

    function take(text) {
        const next = {}
        try {
            const answer = JSON.parse(text)
            for (const symbol of Object.keys(answer)) {
                const quote = answer[symbol]
                const closes = (quote.close || []).filter(c => c !== null)
                const now = quote.fulldayPrice || closes[closes.length - 1]
                const before = quote.previousClose || quote.chartPreviousClose
                if (now > 0) {
                    next[symbol] = { price: inRand(symbol) ? now / 100 : now, change: before > 0 ? (now / before - 1) * 100 : 0 }
                }
            }
        } catch (error) {
            problem = "Could not get the prices"
            return
        }
        problem = ""
        fetched = new Date()
        quotes = next
    }

    // Settings: find something by its name
    property var found: [] // [{ symbol, name, label }]
    property string searchProblem: ""

    function search(text) {
        found = []
        searchProblem = ""
        if (text === "" || searcher.running) {
            return
        }
        searcher.command = ask("https://query1.finance.yahoo.com/v1/finance/search?newsCount=0&quotesCount=6&q=" + encodeURIComponent(text))
        searcher.running = true
    }

    function add(entry) {
        found = []
        if (!list.some(p => p.symbol === entry.symbol)) {
            Config.set("news", "prices", list.concat([{ symbol: entry.symbol, name: entry.name }]))
        }
    }

    function remove(symbol) {
        Config.set("news", "prices", list.filter(p => p.symbol !== symbol))
    }

    readonly property string wanted: list.map(p => p.symbol).join(",")
    onWantedChanged: soon.restart()

    Timer {
        id: soon
        interval: 500
        onTriggered: root.refresh()
    }

    Timer {
        interval: root.problem !== "" ? 60000 : 5 * 60000
        repeat: true
        running: Config.news.ticker
        onTriggered: root.refresh()
    }

    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: root.take(text)
        }
    }

    Process {
        id: searcher
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.found = JSON.parse(text).quotes.filter(q => q.symbol).map(q => {
                        const name = String(q.shortname || q.longname || q.symbol).replace(/\s+/g, " ").trim()
                        return { symbol: q.symbol, name: name.slice(0, 24), label: `${name} (${q.symbol}, ${q.exchDisp || q.quoteType || ""})` }
                    })
                    root.searchProblem = root.found.length === 0 ? "Nothing found" : ""
                } catch (error) {
                    root.searchProblem = "Could not search"
                }
            }
        }
    }
}
