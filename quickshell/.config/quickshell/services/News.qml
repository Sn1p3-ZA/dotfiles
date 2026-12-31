pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// Headlines from the feeds in Config, read by scripts/news.py
Singleton {
    id: root

    readonly property var feeds: Array.from(Config.news.feeds) // [{ name, topic, url }]
    readonly property var topics: feeds.map(f => f.topic).filter((t, i, all) => t && all.indexOf(t) === i)

    property var items: []   // [{ feed, title, link, time }], newest first
    property var broken: []  // names of the feeds that failed last time
    property string problem: ""
    property date fetched: new Date(0)
    property var opened: ({}) // links opened since the shell started
    readonly property bool busy: reader.running

    // The monitor with the card on its wallpaper, or null
    readonly property var cardScreen: {
        if (Config.news.card === "") {
            return null
        }
        return Quickshell.screens.find(s => s.name === Config.news.card)
            || Quickshell.screens.find(s => s !== Monitors.mainScreen) || Monitors.mainScreen
    }

    function find(topic) {
        const urls = feeds.filter(f => topic === "" || f.topic === topic).map(f => f.url)
        return items.filter(i => urls.includes(i.feed))
    }

    // The newest few, with no more than two of one topic, so a busy site can't fill the list
    function mix(count) {
        const used = {}
        return items.filter(item => {
            const feed = feeds.find(f => f.url === item.feed)
            if (!feed) {
                return false
            }
            used[feed.topic] = (used[feed.topic] || 0) + 1
            return used[feed.topic] <= Math.max(2, Math.ceil(count / topics.length))
        }).slice(0, count)
    }

    function about(item) {
        const feed = feeds.find(f => f.url === item.feed)
        return [feed ? feed.name : "", age(item.time)].filter(t => t).join(" · ")
    }

    function age(seconds) {
        if (!seconds) {
            return ""
        }
        const minutes = Math.floor((Time.now.getTime() / 1000 - seconds) / 60)
        if (minutes < 1) return "now"
        if (minutes < 60) return `${minutes} min`
        if (minutes < 24 * 60) return `${Math.floor(minutes / 60)} h`
        const days = Math.floor(minutes / 60 / 24)
        return days === 1 ? "yesterday" : `${days} days`
    }

    function open(item) {
        Quickshell.execDetached(["xdg-open", item.link])
        opened = Object.assign({}, opened, { [item.link]: true })
    }

    function refresh(force) {
        if (reader.running || feeds.length === 0 || (!force && Date.now() - fetched.getTime() < 10 * 60000)) {
            return
        }
        reader.command = [Quickshell.shellPath("scripts/news.py")].concat(feeds.map(f => f.url))
        reader.running = true
    }

    function take(text) {
        let answer
        try {
            answer = JSON.parse(text)
        } catch (error) {
            problem = "Could not read the news"
            return
        }
        const bad = answer.feeds.filter(f => f.problem !== "").map(f => f.url)
        broken = feeds.filter(f => bad.includes(f.url)).map(f => f.name)
        if (bad.length === answer.feeds.length) {
            problem = "Could not get the news"
            return
        }
        problem = ""
        // A feed that failed keeps its older headlines
        items = answer.items.concat(items.filter(i => bad.includes(i.feed))).sort((a, b) => b.time - a.time)
        fetched = new Date() // last, because Morning waits for it
    }

    // Settings: reads the address first, to find out whether it is a feed and its name
    property string addProblem: ""
    readonly property bool adding: tester.running
    signal added

    function add(url, topic) {
        const address = /^https?:\/\//.test(url) ? url : "https://" + url
        if (feeds.some(f => f.url === address)) {
            addProblem = "This feed is already in the list"
            return
        }
        addProblem = ""
        tester.topic = topic
        tester.command = [Quickshell.shellPath("scripts/news.py"), address]
        tester.running = true
    }

    function remove(url) {
        Config.set("news", "feeds", feeds.filter(f => f.url !== url))
    }

    readonly property string wanted: feeds.map(f => f.url).join("\n")
    onWantedChanged: soon.restart()

    Timer {
        id: soon
        interval: 500
        onTriggered: root.refresh(true)
    }

    // The card shows it all the time; the panel asks when it opens
    Timer {
        interval: root.problem !== "" ? 2 * 60000 : 20 * 60000
        repeat: true
        running: root.cardScreen !== null
        onTriggered: root.refresh(true)
    }

    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: root.take(text)
        }
    }

    Process {
        id: tester
        property string topic: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let feed
                try {
                    feed = JSON.parse(text).feeds[0]
                } catch (error) {
                    feed = { problem: "Could not read this address" }
                }
                root.addProblem = feed.problem
                if (feed.problem === "") {
                    const name = (feed.title.split(/ [-–|:] |: /)[0] || feed.url).slice(0, 40)
                    Config.set("news", "feeds", root.feeds.concat([{ name: name, topic: tester.topic, url: feed.url }]))
                    root.added()
                }
            }
        }
    }
}
