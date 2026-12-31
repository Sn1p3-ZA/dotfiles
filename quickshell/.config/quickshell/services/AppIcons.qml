pragma Singleton

import Quickshell

Singleton {
    // The icon for a window class or app name, or "" if there is none
    function forClass(name) {
        if (!name) {
            return ""
        }
        // The app list loads in the background. Reading it makes bindings that call
        // this look again when it is ready or changes.
        const loaded = DesktopEntries.applications.values.length > 0
        const entry = loaded ? DesktopEntries.heuristicLookup(name) : null
        for (const icon of [entry ? entry.icon : "", name, name.toLowerCase()]) {
            const path = !icon ? "" : icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true)
            if (path) {
                return path
            }
        }
        return ""
    }
}
