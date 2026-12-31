# Desktop environment plan

Status: agreed 25 December 2026. Phases 0 to 23 are built, except the backup and sync parts of phase 22. Of phase 24, the folders and Search are built. Each phase below lists what differs from the plan. Section 11 lists what still needs an answer.

Where this disagrees with [DESIGN.md](DESIGN.md), this plan wins.

## 1. Decided

| Topic | Decision |
|---|---|
| Layout | Left menu, time in the centre, right menu |
| Look | Calm solid dark: neutral greys, one accent colour, no blur or glow |
| Scope | Quickshell does everything except the launcher (Wofi), lock screen (Hyprlock) and login screen (SDDM) |
| Monitors | Full bar on the main monitor, slim bar on the other two |
| Workspaces | A fixed set per monitor |
| Calendar | Parked. Arthur is removed completely |
| Settings | Saved to one file, tracked in this repo |
| Extras | AI chat, weather, system monitor, bedtime and focus modes |

## 2. Where things go

Use these rules for any new feature:

1. **Left is for going somewhere:** apps, files, power, Settings.
2. **Centre is for time:** clock, weather, calendar, timers.
3. **Right is for the state of the machine:** sound, network, devices, media, notifications.
4. **Panels hold what you change daily. Settings holds what you change monthly.** A panel links to its Settings page and never copies it.
5. **The bar shows only what you act on or need to notice.** An icon with nothing to say is hidden.
6. **Everything works from the keyboard,** and Escape closes it.

## 3. The bar

Main monitor (DP-1):

```
┌───────────────────────────────────────────────────────────────────────────┐
│ ⌂  1 2 3 4  Window title    │   Fri 25 Dec  01:01   │   ♪ Song  tray  🔊 ᯤ 🔔 │
└───────────────────────────────────────────────────────────────────────────┘
```

Side monitors (DP-2 and HDMI-A-2):

```
┌───────────────────────────────────────────────────────────────────────────┐
│ 5 6 7                       │         01:01         │                         │
└───────────────────────────────────────────────────────────────────────────┘
```

| Item | Click | Scroll | Right-click |
|---|---|---|---|
| Home | Left menu | | Power options |
| Workspace | Go there | Next or previous | |
| Window title | Workspace overview | | Close, float, move |
| Clock | Calendar dropdown | | Copy date |
| Media | Player section of right menu | Change track | Play or pause |
| Tray | The app's own action | Sent to the app | App menu |
| Status icons | Right menu | Volume, on the sound icon | That item's page in the right menu |
| Bell | Notifications in right menu | | Do Not Disturb |

- **Workspaces:** 1-4 on DP-1, 5-7 on DP-2, 8-10 on HDMI-A-2. States are empty, occupied, active and urgent.
- **Shown only when relevant:** microphone or screen in use, recording, staying awake, Do Not Disturb, updates.
- **Tray:** pinned icons stay visible and the rest fold behind an arrow.
- **Fullscreen:** the bar is covered. Volume popups and critical notifications still appear.

## 4. Panels

Only one panel is open at a time. A click outside or Escape closes it. Keyboard shortcuts open panels on the focused monitor, even one with a slim bar.

### Left menu

```
┌──────────────────────────┐
│ Search apps…     Super+R │
│ Pinned   ▢ ▢ ▢ ▢ ▢ ▢     │
│ Places                   │
│   Home                   │
│   Projects               │
│   Downloads              │
├──────────────────────────┤
│ Alex        ⚙ Settings  ⏻ │
└──────────────────────────┘
```

- **Wofi stays the launcher.** `Super+R` works as it does today, and the search row just opens Wofi.
- The left menu is for the mouse: pinned apps, folders, Settings and power. It has no search or app list of its own.
- Wofi gets the shell's colours, font and corners, so the two look related.

### Calendar dropdown

A month grid, weather now and for the next few days, a second time zone if wanted, and timers. The agenda has a reserved place but is hidden while the calendar is parked.

### Right menu

```
┌──────────────────────────────┐
│ [Wi-Fi ›] [Bluetooth ›]      │
│ [VPN ›]   [Do Not Disturb]   │
│ [Night light] [Stay awake]   │
│ 🔊 ━━━━━━━●━━━  Headphones › │
│ 🎙 ━━━━●━━━━━━  Microphone › │
│ ☀ ━━━━━━━━●━━  Monitors   › │
│ ♪ Track, artist   ⏮ ⏯ ⏭     │
│ CPU 12%  GPU 4%  RAM 31%   › │
├──────────────────────────────┤
│ Notifications      Clear all │
│  grouped by app              │
└──────────────────────────────┘
```

A `›` opens details inside the same panel: network list, paired devices, output picker, volume per app, or system graphs. Each has a back button.

### AI chat

A tall side panel on the right, opened with a shortcut. It gets no permanent bar button. It never reads the screen, clipboard or files unless you attach them. A picker at the top chooses Claude or a custom service.

### Notes

A tall side panel on the right, also in the left menu. A note can have a reminder, typed as "tomorrow 9" or "in 20 min". When it is due, the note itself pops up above the notifications, also during Do Not Disturb, and stays until it is done, put off or deleted. While the screen is shared it waits.

## 5. Popups and overlays

| Item | Behaviour | Replaces |
|---|---|---|
| Notifications | Top right of the main monitor, at most 3. Critical ones stay until dismissed | Dunst |
| Volume, mic and brightness | Small bar at the bottom centre of the focused monitor | Nothing today |
| Workspace overview | `Alt+Tab`. Every workspace in use drawn small, most recent first, with app icons where the windows sit. Let go of Alt to switch, or click a window | Nothing before |
| Power menu | Lock, log out, suspend, restart, shut down. All but Lock ask to confirm | `Super+M`, which exits at once |
| Clipboard history | Text and images, searchable, shown in Wofi. Skips content marked as a password | Nothing today |
| Screenshot | Region, window or screen, then copy, save or annotate | Hyprshot shortcut |
| Screen recording | Region or screen, with a bar indicator that stops it | Nothing today |
| Shortcut cheat sheet | Built from the actual keybinds, so it cannot go stale | Nothing today |
| Command menu | `Super+P`. Finds every action, switch and Settings page by name, and files in the cloud. Apps stay in Wofi | Nothing before |
| Password prompt | Asks when an app needs admin rights | hyprpolkitagent |
| Emoji and colour picker | Emoji list in Wofi; Hyprpicker for colours | Nothing today |

Dolphin stays the file manager and Kitty the terminal. The desktop itself stays empty, apart from the news card on one side monitor.

## 6. Settings

Settings is a normal window, about 900 x 640, with pages on the left and search at the top. Changes apply immediately. Each page can be reset to defaults.

| Page | Contents |
|---|---|
| Appearance | Accent colour, font size, corner radius, gaps, animation speed |
| Wallpaper | Picker, one per monitor or shared, slideshow |
| Bar | Which items show, their order, clock format, pinned tray icons |
| Displays | Resolution, refresh rate, position, scale, VRR, main monitor |
| Workspaces | Which numbers belong to which monitor |
| Sound | Default devices, volume limit, hidden devices |
| Network | Wi-Fi, wired details, VPN connections |
| Bluetooth | Pair, forget, auto-connect |
| Cloud storage | Add, connect and remove accounts |
| Notifications | Position, duration, per-app rules, Do Not Disturb schedule |
| Focus and bedtime | Night light times and warmth, bedtime alert, focus modes |
| Power and idle | Dim, lock, screen-off and suspend times |
| Input | Keyboard layout, repeat rate, mouse speed |
| Drawing tablet | Monitor, used part, pressure |
| Shortcuts | View only at first. Editing stays in `keybinds.lua` |
| Default apps | Browser, terminal, files, startup apps |
| Web apps | Add a website as an app, open or remove one |
| Weather and AI | Location, units, AI service |
| About | System details, versions, updates, open logs |

**Left to other apps:** printers, user accounts, disks and full package management.

**Safety:** display changes undo themselves after 15 seconds unless confirmed.

### Where settings are saved

| What | Where | In git |
|---|---|---|
| Your choices | `settings.json`, next to `shell.qml` | No |
| Private values: weather location, API keys | `local.json`, with a `.example` file | No |
| Temporary state: notification history, recent apps | `~/.local/state/quickshell/` | No |
| Notes and their reminders | `~/.local/share/notes/notes.json` | No |
| Cloud accounts, encrypted | `~/.config/rclone/rclone.conf` | No |
| Files generated for Hyprland and its tools, Kitty, Wofi and GTK | Next to each app's config | No |

These apps cannot read `settings.json` directly. The shell fills in a file from `templates/` for each, and their hand-written config includes it. Wofi cannot include files, so its whole stylesheet is generated. If a generated file is missing, the app falls back to its defaults.

## 7. Look

- **Surfaces:** the existing grey steps from DESIGN.md. Raised means lighter, not shadowed.
- **Accent:** one colour, used for active, selected and primary items only. The cyan-green window border becomes this accent.
- **Spacing:** bar, panels and windows share the same outer gap. Today the bar is inset 10px at the sides and windows 20px. Default: 10px.
- **Corners:** 12px for the bar and panels, 10px for windows, 8px for cards and 6px for controls. The bar's current 20px pill shape goes.
- **Font:** IBM Plex Sans for the interface and Google Sans Code in Kitty. The theme currently has no font family setting, so this must be added.
- **Icons:** one SVG set (Lucide). No emoji or text symbols as icons.
- **Motion:** 120-180ms, a fade plus a small slide from the bar. It can be turned off.
- **Readability:** visible keyboard focus, strong text contrast, and never colour as the only signal.
- **Light theme:** not planned, but all colours go through the theme file so it stays possible.

## 8. Shortcuts

| Keys | Action | Today |
|---|---|---|
| `Super+R` | Wofi | Same |
| `Super+P` | Command menu | Free |
| `Super+Space` | Left menu | Free |
| `Super+A` | Right menu | Free |
| `Super+N` | Right menu at notifications | Free |
| `Super+D` | Calendar dropdown | Free |
| `Super+I` | Settings | Free |
| `Super+G` | AI chat | Free |
| `Super+K` | Notes | Free |
| `Super+Shift+N` | News | Free |
| `Super+L` | Lock | Free |
| `Super+M` | Power menu | Exits Hyprland |
| `Super+Shift+V` | Clipboard history | Free |
| `Super+Shift+S` | Screenshot | Same, clipboard only |
| `Super+Shift+R` | Record screen | Free |
| `Super+Ctrl+R` | Save the last 30 seconds | Free |
| `Super+Shift+Q` | Read a QR code | Free |
| `Super+Shift+A` | Next sound output | Free |
| `Super+Shift+M` | Drawing tablet to the next monitor | Free |
| `Super+W` | Tile, scroll or float this workspace | Free |
| `Super+=`, `Super+-` | Volume of the app in front | Free |
| `Super+/` | Cheat sheet | Free |
| `Alt+Tab` | Workspace overview | Free |

`Super+Q`, `C`, `E`, `V`, `F`, `O`, the arrows and the numbers keep their current jobs.

## 9. How it is built

```
shell.qml           starts the pieces, holds no logic
modules/bar/        bar and its items
modules/shell/      panel base, home menu, tray and window menus
modules/system/     right menu and its pages
modules/overlays/   notifications, volume popup, workspace overview, power, capture, cheat sheet, password prompt
modules/time/       calendar dropdown: month, weather, timers
modules/chat/       AI chat
modules/notes/      notes and their reminders
modules/settings/   Settings window, one file per page
modules/ui/         shared controls (exists)
modules/theme/      colours, sizes, fonts, read from settings.json (exists)
services/           one file per system feature, no visuals
```

- One `Panels` service tracks which panel is open and on which monitor. It replaces the separate true/false flags in `GlobalStates`.
- Keybinds use global shortcuts (`hl.dsp.global("quickshell:<name>")`), which are quicker than starting `qs`. Every panel also gets a `qs ipc` command for scripts.
- Quickshell 0.3.2 here already includes modules for notifications, PipeWire, networking, Bluetooth, media, tray, polkit and Hyprland. Prefer these to running shell commands.
- System graphs update only while visible.

| Needs a new package | For |
|---|---|
| `cliphist` | Clipboard history |
| `libqalculate` | Sums in the command menu |
| `zbar` | QR codes |
| `rclone` | Cloud storage |
| `ddcutil` | Brightness of external monitors |
| `satty` | Screenshot annotation |
| `gpu-screen-recorder` | Recording |

Weather uses Open-Meteo, which needs no key. It does receive the location you set.

**If the shell crashes,** you lose the bar and notifications, but Wofi and the terminal still work. Quickshell should restart automatically. It does: `execs.lua` starts it again after a crash. Dunst and hyprpolkitagent stay installed until their replacements have proven reliable.

## 10. Build order

Each phase leaves a working desktop and is committed separately.

### Phase 0: clean up and fix
- Remove Arthur: the API, cache, stores, `modules/calendar/`, routine overlay, config, bar glance and docs. Tag the last commit that has it first.
- Remove the calendar link in `ToastHost.qml`, the calendar IPC commands and the `Super+N` bind.
- Fix the workspace click, which uses the old Hyprland dispatch syntax.
- Fix idle: `hypridle.conf` calls `brightnessctl`, which is not installed, and nothing locks the screen. Add the missing `hyprlock.conf`.
- Give hyprsunset's 21:00 profile a temperature. It already starts, through systemd.
- **Needs sudo:** rebuild Quickshell. It warns that it was built for an older Qt and may crash.
- **Needs sudo:** disable `iwd`. NetworkManager uses `wpa_supplicant`, and the two keep disconnecting each other.

**Done when:** the shell starts with no Arthur code and the screen locks when idle.

### Phase 1: foundation
Settings file, theme tokens, font, icons, `Panels` service, generated app configs, updated DESIGN.md.

**Done when:** changing the accent in `settings.json` updates the shell, window borders, Kitty and Wofi.

### Phase 2: bar
Full and slim bars, fixed workspaces, clock, tray, status icons, window menu.

Status icons open their page in the right menu. The gear on that page opens Settings.

### Phase 3: right menu and popups
Sound, network, Bluetooth, media, notifications, volume popup. Dunst is turned off. `Alt+Tab` was moved here from phase 6.

- Notifications are kept until the shell stops, not saved to disk.
- Popups are hidden while the screen is shared. Urgent ones appear afterwards.
- Dunst is masked, because it would otherwise start again by itself. To go back: `systemctl --user unmask dunst`, then stop Quickshell.

### Phase 4: left menu
Pinned apps, places, power menu, new shortcuts. `Super+Ctrl+Shift+M` still logs out at once, in case the shell is not running.

### Phase 5: Settings window
Appearance, Bar, Displays, Sound, Notifications and Power first, then the other pages. The accent picker moves here from the home menu. GTK apps get the dark look and accent.

- GTK apps and websites are told to prefer dark. To go back: `gsettings reset org.gnome.desktop.interface color-scheme`.
- Changing the terminal or file manager applies at once. Startup apps apply at the next login.

### Phase 6: daily tools
Clipboard, screenshots, recording, cheat sheet, password prompt.

- The clipboard keeps the last 200 items. It skips content that a password manager marks as secret.
- Pending updates are listed in Settings > About. The bar has no icon for available updates, because the tray already shows Arch-Update.
- hyprpolkitagent is turned off. To go back: stop Quickshell, then `systemctl --user enable --now hyprpolkitagent`.

### Phase 7: time and focus
Calendar dropdown, weather, timers, night light, bedtime, focus modes, system monitor graphs.

Bedtime is off until it is turned on in Settings. Weather waits for a town.

### Phase 8: AI chat and lock screen
AI panel, then matching Hyprlock and SDDM themes.

- The AI panel talks to Claude by running the signed-in Claude Code (`claude -p`) with no tools, or to any service that has the OpenAI chat format. The address and model of a custom service go in Settings. Chats are not saved.
- Grok Build is not connected yet. It can be used as a custom service with an xAI key.
- The login screen cannot follow Settings, because it starts before login. Its colours are in `packages/sddm/desktop/theme.conf`. To go back: delete `/etc/sddm.conf.d/desktop.conf`.

### Phase 9: reliability
`update-system`, `clean-caches` and `rebuild-quickshell`, described in the README. The bar shows an icon when a restart is needed, Quickshell was built for another Qt, or the disk is 90% full.

Not doing for now: a firewall, backups to another disk, and a launcher built into the shell.

### Phase 10: web apps
`webapp add` turns a website into an app with its own Chromium window, icon and Wofi entry. The list is in the repo, so a fresh install brings them back.

### Phase 11: windows and apps
- `Super+Shift+letter` goes to an app or starts it: B Zen, D Discord, L Linear, Y YouTube. The list is `appKeys` in `keybinds.lua`.
- `Super+S` shows the scratchpad, starting a terminal in it when empty. `Super+Ctrl+S` moves a window in or out.
- `Super+T` starts or undoes a tab group, and `Super+Tab` changes tab. New windows open as tabs while a group has focus.
- `Super+Ctrl+arrow` moves a window, also into and out of a group.
- File dialogs, confirmation windows and Steam's extra windows float. Picture-in-picture stays in the corner of every workspace.

### Phase 12: small daily tools
- `Super+Shift+T` copies the text in a part of the screen. Tesseract reads it on this machine; other languages need their `tesseract-data-*` package.
- Gaming mode also removes gaps and lets games tear. It comes on with the first game Steam starts and goes when the last one closes. `qs ipc call focus mode gaming` does it by hand.
- The power menu says when an update, a download, a recording or a T3 Code thread on this machine would be cut off.
- `.githooks/pre-commit` checks syntax and looks for private files and secrets.

### Phase 13: phones and tablets
A tile and page in the right menu, and a page in Settings, for devices paired through KDE Connect: battery, ring, send the clipboard or files, and browse files. `scripts/phones.py` talks to KDE Connect. Phone notifications arrive as ordinary ones, which KDE Connect does by itself.

### Phase 14: Dolphin
Dolphin and other KDE apps follow the theme: colours, accent, font and folder colour. Breeze draws them. KDE's own `plasma-integration` is left out on purpose, because it installs half of Plasma. `applications.menu` fills "Open with", which is empty outside Plasma without it.

### Phase 15: notes
Notes with reminders, described in section 4. `services/when.js` reads the typed times. Reminders do not repeat yet, and there are no checklists, colours or pictures.

### Phase 16: command menu and upkeep
- The command menu lists what is in `services/Commands.qml`, with the keys from `keybinds.lua`. It is a panel and not Wofi, because Wofi only searches the text it shows and cannot show keys and On or Off at the right. Restart and the like open the power menu, which still asks.
- `arch-news` shows unread news from archlinux.org, which of your packages it names and whether it may need a step by hand. `update-system` asks before going on. Settings > About shows it too. The first time, it looks back 30 days.
- `desktop-doctor` compares this machine with the repo. It only reports.

### Phase 17: themes, layouts and small helpers
- **Themes:** eight dark sets of colours in `Palettes.qml`, for the shell and every app that follows it, with terminal colours for Kitty. Each keeps the accent and wallpaper last used with it. The login screen does not follow.
- **Layouts:** `Super+W` makes a workspace tile, scroll or float, kept per workspace. Hyprland has no floating layout, so `Layouts.qml` floats the windows and tags them, to know which to put back.
- **Command menu:** sums, units and currencies through `qalc`, which downloads exchange rates at most once a day. Your own commands go in `commands.json`.
- **Instant replay:** `Super+Ctrl+R` saves the last 30 seconds. On while a game is open, unless Settings says otherwise.
- **QR codes:** `Super+Shift+Q`. What a code says stays out of the clipboard history.
- **Sound:** `Super+Shift+A` goes to the next output.
- **Crashes:** a notification for installed apps, not for programs being developed. Its button sends the crash report to the AI chat, without the command line, your home folder's name or the computer's name.
- **Weekly check:** `desktop-doctor.timer`. The five-minute check also finds a full `/run/user` and desktop parts that never rest.

### Phase 18: news and prices
- **Ticker:** currencies, shares and indexes in the bars of the side monitors, from Yahoo Finance every 5 minutes. It needs no key, but is not an official service. It stands still, and turns over a line at a time only when not everything fits.
- **News:** `scripts/news.py` reads RSS and Atom feeds every 20 minutes. The newest six are on the wallpaper of one side monitor, at most two of a topic. `Super+Shift+N` shows them all.
- Both lists are in Settings > News and prices, and in `settings.json`.

### Phase 19: morning summary
Weather, reminders due today, prices and four news stories on one card, at the top of the main monitor. It appears once a day, the first time the computer is used after 05:00 and until noon. It waits for the lock screen, a game or a shared screen, and never takes the keyboard. `Super+P`, "Morning summary" shows it at any time.

Claude picks the stories through the signed-in Claude Code, and gets public headlines and nothing else. Without Claude the card shows the newest headlines. The settings are under Focus and bedtime.

### Phase 20: shortcuts, sound and wallpapers
- **Shortcuts:** Settings > Shortcuts changes the keys of a shortcut, turns it off, or adds one for an app. The keys in `keybinds.lua` are the defaults, and each one's name there. The user's choices are in `settings.json` and reach Hyprland through `hyprland/shortcuts.lua`. Pressing an app's shortcut goes to its window if it is open.
- **Sound presets:** Flat, More bass and Clear voices, on the Sound page. Each is a PipeWire filter in front of the output, run by the shell; Flat runs nothing. Recordings keep the original sound.
- **App volume:** `Super+=` and `Super+-` change only the app in front.
- **Steam games:** in the command menu, with the hours played. Read from Steam's own files.
- **Wallpaper:** by the time of day (the brighter half of the folder by day), or Bing's or NASA's picture of the day. Off by default. A monitor with its own picture keeps it, and the last two weeks of pictures are kept.
- **Countdowns:** in the calendar and the morning summary. Off by default.

### Phase 21: replies, snooze and recording your voice
- **Replies:** a notification whose app allows it gets a Reply button, in the popup and in the list. Enter sends, Escape cancels. The popup holds the keyboard until then. KDE Connect passes on the ones Android apps offer. Chromium can too, but only for sites that ask for it; WhatsApp Web does not (it keeps replies for its own desktop app).
- **Snooze:** the clock on a notification puts it away for 10 minutes, an hour or until tomorrow at 09:00. It comes back as a popup, also during Do Not Disturb. It is kept in `snoozed.json` in the shell's state folder; after a restart it comes back without its buttons. If its app withdraws it, it is gone.
- **Recordings:** the capture menu chooses whether they hear the computer, the microphone or both, in one track. Instant replay hears only the computer.

### Phase 22: cloud storage
rclone does the work, because rsync cannot talk to cloud providers. An account can be used in three ways, built in this order:

1. **Browse (built):** a connected account is a folder in `~/Cloud`. Files download when opened, and at most 10 GB per account stays on the disk.
2. **Back up (not built):** a one-way copy of chosen folders on a schedule. Replaced and deleted files go to a dated folder in the cloud. `node_modules`, build folders and `.env` files are skipped, and `~/Projects` is not chosen by default.
3. **Sync (not built, last):** both ways, for chosen folders. It shows what the first run would do, and stops when too many files would be deleted.

| Providers | How |
|---|---|
| Google Drive, OneDrive, Dropbox | Sign in through the browser. Google needs a client ID of your own, because rclone's shared one ends in 2026 |
| Nextcloud, WebDAV, SFTP, S3 (also R2, B2 and MinIO) | A form in Settings |
| Box, pCloud, Filen, SMB, Mega, Koofr, Jottacloud | rclone's own questions in a terminal for now |
| Proton Drive, iCloud Drive | The same, but rclone calls them experimental. iCloud signs out every 30 days |
| Google Photos | No; rclone has given up on it |

- Settings > Cloud storage adds and removes accounts. The right menu has a tile and page once there is one. The bar shows an icon only while something waits to be uploaded or an account has a problem.
- `scripts/cloud.py` talks to rclone, and `cloud-mount@.service` keeps an account connected, also when the shell restarts.
- Accounts are not in this repo. They are in `~/.config/rclone/rclone.conf`, encrypted with a key from the keyring.
- Changes made without a network are uploaded later. An account with such changes cannot be removed.
- SFTP only connects to servers that are already in `~/.ssh/known_hosts`.

### Phase 23: drawing tablet
Built and tried with a simulated tablet, not yet with a real one. Hyprland does pressure and mapping; `services/Tablets.qml` turns the choices in `settings.json` into its settings, through `hyprland/input.lua`.

- **Driver:** the kernel's, which covers Wacom and many Huion, XP-Pen and Gaomon tablets. OpenTabletDriver from the AUR only for a tablet the kernel does not know: it turns the kernel's tablet drivers off, so it is one or the other. It is not in the package list.
- **Settings > Drawing tablet**, kept per tablet: the monitor (the main one at first, because three side by side distort a drawing), the part of the tablet to use, "Keep proportions", left-handed, and moving like a mouse.
- **Pen:** the pressure range, the eraser button and a place to try them. These are the same for all tablets, because Hyprland has no such setting per tablet.
- **Right menu:** a tile while a tablet is connected. Click it, or press `Super+Shift+M`, for the next monitor.
- **Drawing mode:** a focus mode that is quiet, stays awake and has no night light, so colours are right.
- **The tablet's own buttons** cannot be shortcuts. Hyprland passes them only to the app in front, which decides what they do.
- **No rotation**, only left-handed: the drivers turn a quarter only for tablets with a screen.

### Phase 24: files from all clouds together
One rule for every type of file: one folder that shows everything of that type, wherever it is. The clouds are not merged into one drive. The accounts stay as they are in `~/Cloud`. Built in this order:

1. **Folders (built):** `~/Cloud/Documents` and `~/Cloud/Pictures` show the chosen folders of all accounts and of this computer together. Videos and Music can follow in the same way.
2. **Search (built):** files of all connected accounts in the command menu, after the actions.
3. **Move to the cloud (not built):** an action for files on this computer, or in another account. It checks the copy before it removes the original.
4. **Gallery (not built, last):** the pictures of `~/Cloud/Pictures` by date, with folders to hide, such as 9GAG and Screenshots. OneDrive has small previews ready, about 8 KB each, so nothing is downloaded until a photo is opened. Few photos have the date they were taken, so a date in the name comes next, and then the date of the file. Possible duplicates are grouped, never deleted. View only at first. Google Photos cannot be read by other apps; its photos have to be exported with Google Takeout first.

- Each type has a home account for new files. A new file in a folder goes to the account that has that folder, and a changed file stays in its own account.
- Nothing moves by itself, not even from this computer to a cloud.
- `~/Documents` and `~/Pictures` stay the system's own folders, where apps and screenshots save, so that saving never needs a network. They are one of the places in the combined folder.
- Links on this computer stay links, so removing one never touches what it points to.
- OneDrive needs over a minute to list a folder with 10,000 photos. So rclone keeps the lists of providers that report changes, and the combined folder reads them ahead after login. Changes made elsewhere show within about a minute. Other providers are asked again after 5 minutes.
- Not chosen: a synced copy of everything. OneDrive holds 418 GB, and this disk has 199 GB free.
- Two files with the same name are both shown. The first account keeps the name, so that a path never starts to mean another file; the other is shown as `name (account)`.
- An account that is not connected is left out, and Settings and the right menu say so. New files for a home that is not connected are refused, not put elsewhere.
- `scripts/cloud-library.py` is a small filesystem on top of the accounts' folders, because rclone's own `union` and mergerfs hide one of two files with the same name. `cloud-library@Documents.service` runs it. It follows `~/.config/rclone/library.json`, which `scripts/cloud.py` writes.
- `scripts/cloud-search.py` keeps a list of names, folders and dates per account in `~/.cache/desktop-cloud`, so typing asks nothing over the network. Results are ranked by name first, then by date. `node_modules`, `.git` and Python's libraries are left out, and so are OneNote notebooks, which rclone cannot open.
- OneDrive is asked only for what changed, at most every 5 minutes, because listing 100,000 files takes minutes. Folders that others share are not in those changes, so they are listed every 6 hours. Every other provider is listed again as a whole, at most every 6 hours.
- Only names are searched, not what is in the files. That would mean downloading them all.
- It is not a backup: every file is still in one cloud only.

### Later
Full calendar, light theme.

## 11. Open questions

The default is what was built. Only question 1 leaves something unfinished.

| # | Question | Default | Needed by |
|---|---|---|---|
| 1 | Does the AI panel talk to grokbot? If so, how is it reached? | Decide later | Phase 8 |
| 2 | Will grokbot also supply calendar and tasks one day? | Unknown, so nothing is built for it | Later |
| 4 | Is DP-1 the main monitor? | Yes | Phase 2 |
| 5 | Show the window title in the bar? | Yes | Phase 2 |
| 6 | Which VPNs need a toggle? NetBird, Tailscale and ZeroTier are all running | Status for all three, a toggle for the first two | Phase 3 |
| 7 | Where do notifications go while you share your screen? | History only, no popups | Phase 3 |
| 8 | Idle times? | Dim at 5 minutes, lock at 10, screen off at 12, never suspend | Phase 0 |
| 9 | Second time zone in the calendar dropdown? | None | Phase 7 |
| 10 | What should bedtime do? | Warm the screen, then one alert you can snooze | Phase 7 |
| 11 | Which focus modes? | Work, Gaming and Sleep | Phase 7 |
| 12 | Which drawing tablet is it? | Unknown; the kernel driver first | Phase 23 |
| 13 | Which folders should be backed up to the cloud, and where? | None | Phase 22, step 2 |
| 14 | Which clouds besides OneDrive? | Unknown; the photos are in OneDrive | Phase 24, step 4 |
