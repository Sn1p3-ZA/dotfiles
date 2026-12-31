# Shell design

The visual rules for the desktop. What gets built, and where it goes, is in [DESKTOP-PLAN.md](DESKTOP-PLAN.md).

Calm, solid and dark. Structure over decoration: no glow, gradients, glass or blur.

The values live in `modules/theme/Styling.qml`. This page explains how to use them.

## What the user can change

These are in `settings.json` under `appearance`:

| Key | Default | Meaning |
|---|---|---|
| `theme` | `graphite` | The set of colours, from `modules/theme/Palettes.qml` |
| `accent` | `#6aa84f` | Active, selected and primary items |
| `fontFamily` | `IBM Plex Sans` | Interface font |
| `fontScale` | `1` | 0.75 to 1.5 |
| `gap` | `10` | Between bar, panels, windows and screen edge. 0 to 40 |
| `radius` | `12` | Bar and panel corners. Smaller parts scale from it. 0 to 20 |
| `animationSpeed` | `1` | 2 is twice as fast, 0 is off |

`Styling` checks every value, so a bad one falls back or is limited and never breaks the shell.

## Colours

Each theme in `Palettes.qml` fills in the same tokens. These are the values of Graphite, the default. A new theme needs a contrast of at least 4.5 for `textMuted` on `card`, and 4 for `danger` on `panel`.

| Token | Value | Use |
|---|---|---|
| `shellBg` | `#141414` | Terminal and lock screen background |
| `panelBackground` | `#1b1b1b` | Bar and panels |
| `surfaceCard` | `#242424` | Cards and input fields |
| `surfaceRaised`, `surfaceRow` | `#2e2e2e` | Rows, hover, raised cards |
| `buttonSurface` | `#3b3b3b` | Buttons, inactive window border |
| `textPrimary` | `#f0f0f0` | Main text |
| `textSecondary` | `#c8c8c8` | Supporting text |
| `textMuted` | `#9a9a9a` | Captions and hints |
| `danger`, `warning`, `success`, `info` | | Status only |

- Raised means lighter. No shadows.
- The accent never carries status, because the user can change it. Use `success` for success, even though it is also green by default.
- Text on the accent uses `accentInk`, which switches between dark and light by itself. For any other colour, use `Styling.inkOn(color)`.
- Colour is never the only signal.

## Type

IBM Plex Sans for the interface, Google Sans Code in Kitty.

| Token | Size |
|---|---|
| `bar` | 16 |
| `title` / `section` | 22 / 20 |
| `subtitle`, `tooltip` | 13 |
| `caption` | 12 |
| `small` / `micro` | 11 / 10 |

Use `StyledText`, never a bare `Text`, or the font setting will not reach it.

## Shape and spacing

| Part | Value at the defaults |
|---|---|
| Bar height | 40 |
| Bar and panel corners | 12 |
| Window corners | 10 |
| Card / control / small block corners | 8 / 6 / 4 |
| Control height | 32, small 28 |
| Icon button / icon | 30 / 20 |
| Spacing steps | 4, 6, 8, 10, 12, 16 |

Nothing overflows its parent. Pills are for small status badges only.

## Icons

Lucide SVGs in `assets/icons/`, drawn with `IconHandler` or `IconButton`. No emoji or text symbols. Add icons from <https://lucide.dev> when something needs them.

## Bar

Build everything in the bar from `BarItem`. It handles the hover highlight, tooltip, mouse buttons and scrolling. The active workspace is filled with the accent on the monitor you are using, and grey on the others.

## Panels

Build every panel with `PanelSurface`. It handles position, monitor, Escape and clicks outside. `Panels` tracks which one is open. Let only the content ask for keyboard focus, or the arrow keys stop working.

## Settings pages

Build each page from `SettingsPage`, `Group` and the row types in `modules/settings/`. Save with `Config.set(section, key, value)`, and put the default in `Config.qml` so Reset works.

## Other apps

Hyprland and its tools, Kitty, Wofi and GTK get their look from `templates/`. Quickshell fills in `{{accent}}` and similar, and rewrites the app's file when a value changes. Edit the template, not the generated file. The available names are in `modules/theme/AppThemes.qml`.
