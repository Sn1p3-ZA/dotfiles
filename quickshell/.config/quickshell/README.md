# Quickshell desktop shell

The desktop around Hyprland: bar, menus, notifications, Settings, screenshots, calendar dropdown and AI chat. Press `Super+/` for all shortcuts.

- [design/DESKTOP-PLAN.md](design/DESKTOP-PLAN.md): what is being built, and in what order
- [design/DESIGN.md](design/DESIGN.md): visual design. The plan wins where they disagree
- [modules/ui/BASE.md](modules/ui/BASE.md): shared controls and how to bind forms

| Path | Contents |
|---|---|
| `settings.json` | Your choices, written by the Settings window. Editing it by hand works too. Not in git; defaults are in `services/Config.qml` |
| `local.json` | Your town and the AI key. Not in git; `local.example.json` shows the format |
| `shell.qml` | Entry point and IPC |
| `modules/bar/` | The bar and its items |
| `modules/shell/` | The base for panels, home menu, tray menu, window menu |
| `modules/system/` | The right menu and its pages |
| `modules/overlays/` | Notification popups, volume popup, Alt+Tab overview, power menu, capture menu, cheat sheet, password prompt |
| `modules/settings/` | The Settings window, one file per page |
| `modules/time/` | Calendar dropdown: month, weather, second clock, timers |
| `modules/chat/` | AI chat |
| `modules/ui/` | Shared controls |
| `modules/theme/` | Colours, sizes, spacing |
| `modules/state/` | Which panel is open, clock |
| `services/` | One file per system feature, without visuals. Default settings are in `Config.qml` |
| `templates/` | Sources for the files generated for Hyprland and its tools, Kitty, Wofi and GTK |
| `scripts/` | Screenshots, and the clipboard and emoji lists in Wofi |

From a terminal or script:

```bash
qs ipc call panels toggle home            # or calendar, system, chat, power, capture, keys
qs ipc call panels page notifications     # or wifi, bluetooth, vpn, sound, brightness, focus, load
qs ipc call panels settings displays      # any Settings page
qs ipc call panels overview
qs ipc call panels close
```

Keybinds use the global shortcuts in `shell.qml` and `Overview.qml` instead.

This shell receives desktop notifications, so no other notification daemon may run. If Dunst is installed, turn it off with `systemctl --user mask --now dunst`.

It also asks for admin passwords, so no other polkit agent may run. To use hyprpolkitagent again, stop Quickshell and run `systemctl --user enable --now hyprpolkitagent`.

`qs kill` stops the shell. Start it again with `env -u HL_INITIAL_WORKSPACE_TOKEN quickshell`; without the `env` part its windows may open on the wrong workspace.
