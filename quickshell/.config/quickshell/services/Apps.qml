pragma Singleton

import Quickshell

import qs.services

// Finding and starting apps
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values.slice()
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var pinned: Array.from(Config.menu.pinned).map(entry).filter(e => e !== null)

    function entry(id) {
        return all.find(e => e.id === id) || null
    }

    // The app a window belongs to, or null
    function ofWindow(windowClass) {
        return all.length > 0 && windowClass ? DesktopEntries.heuristicLookup(windowClass) : null
    }

    function isPinned(id) {
        return Array.from(Config.menu.pinned).includes(id)
    }

    function togglePin(id) {
        const now = Array.from(Config.menu.pinned)
        Config.set("menu", "pinned", isPinned(id) ? now.filter(p => p !== id) : now.concat([id]))
    }

    function openFolder(path) {
        Quickshell.execDetached([Config.apps.files, Config.expandHome(path)])
    }

    function openLauncher() {
        Quickshell.execDetached(["wofi", "--show", "drun", "-i", "--allow-images"])
    }
}
