pragma Singleton

import Quickshell
import QtQuick

import qs.services

// The look of the shell. Colours come from the theme in Palettes, other choices from
// Config; everything else is fixed here.
Singleton {
    id: root

    readonly property var palette: Palettes.current

    readonly property QtObject colors: QtObject {
        readonly property color shellBg: root.palette.background
        readonly property color panelBackground: root.palette.panel
        readonly property color surfaceCard: root.palette.card
        readonly property color surfaceRaised: root.palette.raised
        readonly property color surfaceRow: root.palette.raised
        readonly property color textPrimary: root.palette.text
        readonly property color textSecondary: root.palette.textSecondary
        readonly property color textMuted: root.palette.textMuted
        readonly property color textInactive: root.mix(textMuted, panelBackground, 0.4)
        readonly property color textDisabled: root.mix(textMuted, panelBackground, 0.55)
        readonly property color textFaint: Qt.rgba(1, 1, 1, 0.35)
        readonly property color accent: Config.normaliseHex(Config.appearance.accent) || root.palette.accent
        readonly property color accentInk: root.inkOn(accent)
        readonly property color placeholder: root.mix(textMuted, panelBackground, 0.12)
        readonly property color buttonSurface: root.palette.button
        readonly property color buttonSurfaceDisabled: root.mix(surfaceCard, panelBackground, 0.5)
        readonly property color buttonBorderDisabled: root.mix(surfaceCard, surfaceRaised, 0.5)
        readonly property color borderSubtle: Qt.rgba(1, 1, 1, 0.12)
        readonly property color borderStrong: Qt.rgba(1, 1, 1, 0.18)
        readonly property color borderError: root.palette.danger
        readonly property color hoverHighlight: Qt.rgba(1, 1, 1, 0.10)
        readonly property color hoverHighlightStrong: Qt.rgba(1, 1, 1, 0.12)
        readonly property color info: root.palette.info
        readonly property color danger: root.palette.danger
        readonly property color error: root.palette.danger
        readonly property color success: root.palette.success
        readonly property color warning: root.palette.warning
        readonly property color badgeNeutral: "#5f6368"
        readonly property color badgeSuccess: root.palette.success
        readonly property color badgeWarning: root.palette.warning
        readonly property color badgeDanger: root.palette.danger
        readonly property color scrim: Qt.rgba(0, 0, 0, 0.45)
        readonly property color transparent: "transparent"
    }

    readonly property QtObject fonts: QtObject {
        // Quotes and braces would break the generated app configs
        readonly property string family: Config.appearance.fontFamily.replace(/[^\w .-]/g, "").trim() || "IBM Plex Sans"
        readonly property real scale: Math.max(0.75, Math.min(1.5, Config.appearance.fontScale))

        readonly property int bar: Math.round(16 * scale)
        readonly property int workspace: Math.round(15 * scale)
        readonly property int tooltip: Math.round(13 * scale)
        readonly property int title: Math.round(22 * scale)
        readonly property int section: Math.round(20 * scale)
        readonly property int subtitle: Math.round(13 * scale)
        readonly property int small: Math.round(11 * scale)
        readonly property int caption: Math.round(12 * scale)
        readonly property int micro: Math.round(10 * scale)
    }

    readonly property QtObject sizes: QtObject {
        readonly property int gap: Math.max(0, Math.min(40, Config.appearance.gap))
        readonly property int barHeight: 40
        readonly property int barSideMargin: 12
        readonly property int icon: 20
        readonly property int modalMaxWidth: 420
    }

    readonly property QtObject radii: QtObject {
        readonly property int base: Math.max(0, Math.min(20, Config.appearance.radius))
        readonly property int bar: base
        readonly property int panel: base
        readonly property int menu: base
        readonly property int window: Math.max(0, base - 2)
        readonly property int card: Math.round(base * 2 / 3)
        readonly property int tooltip: card
        readonly property int small: Math.round(base / 2)
        readonly property int menuItem: small
        readonly property int block: Math.round(base / 3)
        readonly property int progress: 2
    }

    readonly property QtObject spacing: QtObject {
        readonly property int barContent: 16
        readonly property int workspace: 8
        readonly property int tray: 4
        readonly property int panel: 10
        readonly property int panelInner: 12
        readonly property int section: 6
        readonly property int tight: 4
    }

    readonly property QtObject animation: QtObject {
        readonly property bool enabled: Config.appearance.animationSpeed > 0
        readonly property int hoverFast: root.duration(80)
        readonly property int hover: root.duration(100)
        readonly property int opacity: root.duration(150)
    }

    readonly property QtObject controls: QtObject {
        readonly property int height: 32
        readonly property int heightSmall: 28
        readonly property int paddingHorizontal: 12
        readonly property int borderWidth: 1
        readonly property int iconButtonSize: 30
    }

    function duration(ms) {
        const speed = Config.appearance.animationSpeed
        return speed > 0 ? Math.round(ms / Math.min(4, speed)) : 0
    }

    // From one colour towards another; 0 is the first, 1 the second
    function mix(from, to, amount) {
        const a = Qt.color(from)
        const b = Qt.color(to)
        const step = key => a[key] + (b[key] - a[key]) * amount
        return Qt.rgba(step("r"), step("g"), step("b"), 1)
    }

    // "#rrggbb", dropping any transparency
    function hex(color) {
        const text = Qt.color(color).toString()
        return "#" + text.slice(-6)
    }

    // Contrast ratio from 1 to 21, as defined by WCAG
    function contrast(a, b) {
        const la = luminance(Qt.color(a))
        const lb = luminance(Qt.color(b))
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
    }

    function luminance(c) {
        const linear = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }

    // Dark or light text, whichever is easier to read on the given colour
    function inkOn(color) {
        return contrast(color, "#1a1a1a") >= contrast(color, "#ffffff") ? "#1a1a1a" : "#ffffff"
    }

    function severityColor(severity) {
        if (severity === "success") return colors.badgeSuccess
        if (severity === "warning") return colors.badgeWarning
        if (severity === "danger" || severity === "error") return colors.badgeDanger
        if (severity === "info") return colors.info
        return colors.badgeNeutral
    }

    function severityOnColor(severity) {
        if (severity === "neutral" || severity === "" || severity === "info") {
            return colors.textPrimary
        }
        return colors.accentInk
    }
}
