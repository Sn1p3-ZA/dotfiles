# Dotfiles

Hyprland, Quickshell, Kitty, Wofi, and GTK config for Arch Linux. Each app is a [GNU Stow](https://www.gnu.org/software/stow/) package: the folder mirrors `$HOME`, and Stow symlinks it into place. Editing a file in this repo edits the live config.

```
dotfiles/
  install.sh
  packages/pacman.txt    official packages
  packages/aur.txt       AUR packages (paru or yay)
  packages/gpu/, extras/, laptop.txt  packages for some computers
  hypr/.config/hypr/
  quickshell/.config/quickshell/
  kitty/.config/kitty/
  wofi/.config/wofi/
  gtk/.config/gtk-3.0/, gtk-4.0/
  packages/sddm/         login screen theme
  kde/                   colours, font and app menu for Dolphin and other KDE apps
  bin/.local/bin/        helper scripts
```

`packages/` holds the install lists and the login screen theme. It is not a Stow package. Dot directories (`.git`, `.githooks`, `.agents`) stay in the repo and are not linked into `$HOME`.

## Your choices

These files belong to one machine. Git ignores them, so an update never touches them. Back them up yourself if you want to keep them.

| File | Contents |
|---|---|
| `~/.config/quickshell/settings.json` | Everything you choose in Settings, including monitors |
| `~/.config/quickshell/local.json` | Your town and AI key |
| `~/.config/quickshell/commands.json` | Your own commands |
| `~/.config/webapps/list.txt` | Your web apps |

Git also ignores the theme files that Quickshell generates for other apps. The full list is in `.gitignore`.

## Day to day

Edit files here. Hyprland picks up `hyprland.lua` with:

```bash
hyprctl reload
```

Quickshell reloads its QML on its own. Kitty and Wofi read their config the next time they start.

## Updates and clean-up

| Command | What it does |
|---|---|
| `update-system` | Shows new Arch news and asks whether to go on, updates Arch, AUR and Flatpak packages, removes old downloads, then lists what still needs doing |
| `arch-news` | Shows the Arch news you have not read. `--all` also shows older news |
| `desktop-doctor` | Checks links, packages, services, generated files and configs, and says how to fix what is wrong. It changes nothing |
| `rollback-system` | Puts the system back to a snapshot, such as the one from before an update |
| `clean-caches` | Keeps the newest two versions of each package and removes other downloads. `--dry-run` only looks |
| `rebuild-quickshell` | Builds Quickshell for the Qt version that is installed now |

The Update button in Settings > About runs `update-system`. If you chose snapshots, there is one from before and after every pacman run, however it was started. See [Undo an update](#undo-an-update).

`desktop-doctor` also runs by itself every Saturday, and only shows a notification when something is wrong.

An icon in the bar appears when a restart is needed, Quickshell was built for another Qt, the disk is 90% full, the session's own space in `/run/user` is 80% full, or a part of the desktop has kept the processor busy for over 10 minutes.

## Undo an update

This needs Btrfs, with the system in a subvolume of its own such as `@`. `archinstall` does that when you choose Btrfs with subvolumes. `rollback-system --check` says whether it works on your computer.

```bash
rollback-system          # choose a snapshot from a list, then restart
rollback-system undo     # go back to how it was before that
rollback-system clean    # delete the systems that rollbacks kept
```

- Your files in `/home` stay as they are. Only the system goes back.
- Kernels in `/boot` are not part of a snapshot, so it puts back the ones that belong to it.
- **The desktop does not start:** press `Ctrl+Alt+F3`, log in and run `~/.local/bin/rollback-system`.
- **The computer does not start:** with GRUB, choose a snapshot in the boot menu, log in and run the same command. A snapshot started this way is read-only, so the desktop itself may not start in it.
- **To get one file back:** the snapshots are in `/.snapshots` and `/home/.snapshots`, which only root can open.

## Backup

Snapshots are on the same disk, so they do not help when that disk breaks. The installer can copy them to another Btrfs disk every day or week, with `btrbk`. Mount that disk first, and it appears in the menu. To add it later, run `install.sh --snapshots --set backup=/mnt/disk`.

The copies are in `desktop-backups` on that disk: one folder for each time, that you can open like any other as root. It holds the system and `/home`. Other subvolumes, and `/boot`, are not in it. If the backup disk is not encrypted, neither are the copies.

## Your own commands

`Super+P` finds actions, and works out sums such as `15% of 240` or `20 usd in eur`. Add your own commands to `~/.config/quickshell/commands.json`; they appear as soon as you save:

```json
{ "name": "Disk use", "run": "df -h", "terminal": true, "icon": "hard-drive", "words": "space" }
```

Only `name` and `run` are needed. `terminal` shows what the command prints, `words` are other words to find it by, and `icon` is a name from `assets/icons`.

## News and prices

Change the keys, or give an app its own shortcut, in Settings > Shortcuts. The keys in `keybinds.lua` are the defaults.

`Super+P` also starts your Steam games. `Super+=` and `Super+-` change the volume of the app in front only. The sound presets are on the Sound page of the right menu.

Point at a notification and click its clock to snooze it. Messages from apps that allow it can be answered in the notification.

Recordings hear the computer. Turn on your microphone in the capture menu, or with `Super+P`, "Microphone in recordings".

These are off until you choose them: a picture of the day or wallpapers by the time of day (Settings > Wallpaper), and countdowns in the calendar (Settings > Weather and AI).

The side monitors show currencies and share indexes in their bars, and one of them has the latest headlines on its wallpaper. `Super+Shift+N` opens all the news. Choose the prices and the feeds in Settings > News and prices.

The first time you use the computer each morning, a card sums up the weather, today's reminders, prices and the main news. `Super+P`, "Morning summary" shows it again. Turn it off in Settings > Focus and bedtime.

## Cloud storage

Add Google Drive, OneDrive, Dropbox, Nextcloud, WebDAV, SFTP or S3 in Settings > Cloud storage. Each connected account is a folder in `~/Cloud`. Files download when you open them, and changes are uploaded a few seconds after you save.

"Documents everywhere" and "Pictures everywhere" on that page show the folders of all accounts and of this computer in `~/Cloud/Documents` and `~/Cloud/Pictures`, which are also in the sidebar of the file manager. Nothing is copied: each file stays where it is. New files go to the place you choose, or to the one that already has the folder. If two places have a file with the same name, one shows its place, such as `report (onedrive).docx`. Files of an account that is not connected are missing until it is back. This is not a backup.

Screenshots and apps still save to `~/Pictures`, so they work without a network, and show up in `~/Cloud/Pictures`. They are only on this computer until you move them.

`Super+P` also finds files in all connected accounts by name, or by name and folder, such as `work invoice`. Enter opens a file and `Shift+Enter` shows it in its folder. The lists of names are in `~/.cache/desktop-cloud`. Making the first one can take minutes. After that, changes made elsewhere show up within about half an hour for OneDrive and six hours for other accounts.

Google needs a client ID of your own; the page links to the steps. For other providers, "Set up" asks rclone's own questions in a terminal.

The accounts are in `~/.config/rclone/rclone.conf`, outside this repo and encrypted with a key in your keyring. On a new machine, add them again.

## Drawing tablet

Plug it in, and it draws on the main monitor. `Super+Shift+M` moves it to the next one. Settings > Drawing tablet has the used part of the tablet, left-handed use and the pressure, with a place to try it. The Drawing focus mode turns off notifications and the night light.

If nothing happens when you plug it in, Linux may not know the tablet. `opentabletdriver` in the AUR knows more of them, but replaces the drivers for all tablets.

## Web apps

A web app is a website in its own Chromium window, listed in Wofi like any other app. Zen stays the default browser.

Add one in Settings > Web apps, or in a terminal:

```bash
webapp add "YouTube" youtube.com    # an icon file or address can follow
webapp remove "YouTube"
webapp list
```

The list is `~/.config/webapps/list.txt`, with a line such as `YouTube | https://youtube.com` for each. After editing it by hand, run `webapp sync`. All web apps share one Chromium profile, so you sign in once per site.

## Before a commit

`.githooks/pre-commit` stops a commit that has broken Lua, QML, shell, Python or JSON, a private file, or something that looks like a password. `./install.sh --link` turns it on. `git commit --no-verify` skips it once.

## Add an app

Create a package whose layout matches `$HOME`, then link:

```bash
mkdir -p mako/.config/mako
printf '%s\n' 'font=monospace 10' > mako/.config/mako/config
./install.sh --link
```

`~/.config/mako` becomes a symlink into this repo. Add the Arch package name to `packages/pacman.txt` or `packages/aur.txt` if a fresh install should pull it in.

## Install

You need [Arch Linux](https://archlinux.org/download/) with a network connection and a user that can use `sudo`. In `archinstall`, choose the "Minimal" profile: this installer adds the rest. The "Hyprland" profile works too, but leaves you with a few programs this desktop does not use, such as Dunst. Then, as that user:

```bash
sudo pacman -Syu git
git clone https://github.com/Sn1p3-ZA/dotfiles.git ~/Projects/dotfiles
~/Projects/dotfiles/install.sh
```

Any folder in your home is fine, but leave it there afterwards: the desktop runs from it.

The installer looks at your computer and opens a menu with everything you can choose: extra apps, graphics driver, keyboard, login screen, snapshots and backup. Then it shows all it will do, and starts when you agree. `b` goes back to the menu. Files of yours that are in the way move to `~/.config-backup/<date>/`. Restart when it is done.

| Command | What it does |
|---|---|
| `install.sh` | Installs everything. Running it again is safe, and continues after an error |
| `install.sh --dry-run` | Prints the steps and changes nothing |
| `install.sh --yes --with gaming,vpn --set backup=/mnt/disk` | Asks nothing. `--help` lists all choices |
| `install.sh --update` | Gets the newest version of this desktop, and installs what is new. It stops if you changed the desktop's own files |
| `install.sh --uninstall` | Removes the links and puts back the files it moved. Packages stay |

`--packages`, `--link`, `--services`, `--login-screen`, `--system` and `--snapshots` do only that part. Your choices are remembered for the next time. Run `--system` again after changing `quickshell-qt-check`.

Good to know:

- The whole system is updated first, because Arch does not support installing new packages on an old system.
- NetworkManager takes over the network after the restart. Choose your Wi-Fi network again, and enter a fixed address again if you had one.
- NVIDIA cards older than the GTX 16 and RTX 20 series get the free driver, which is slower. The AUR has older NVIDIA drivers.
- The log is in `~/.local/state/desktop-install/`.

### Packages

| List | Installed |
|---|---|
| `packages/pacman.txt`, `packages/aur.txt` | Always |
| `packages/gpu/` | For the graphics cards it finds |
| `packages/laptop.txt` | When there is a battery |
| `packages/btrfs/` | For the snapshots and the backup you chose |
| `packages/extras/` | When chosen. A new file there is a new extra: `# about:` is the text of the question and `# enable:` a service to turn on. `aur/` marks a package from the AUR |

### While Hyprland runs

Hyprland writes a generated `hyprland.lua` as soon as `~/.config/hypr` is missing. So `install.sh` never unlinks the `hypr` package while Hyprland is running, and moves such a generated file aside.

## Licence

[MIT](LICENSE). Some parts come from others and keep their own licence:

- The icons in `quickshell/.config/quickshell/assets/icons/` are from Lucide ([ISC and MIT](quickshell/.config/quickshell/assets/icons/LICENSE)).
- `kitty/.config/kitty/kitty.conf` is the example config of [Kitty](https://github.com/kovidgoyal/kitty) with changes (GPL-3.0).
- `.agents/skills/` is from [caveman](https://github.com/JuliusBrussee/caveman) ([Apache-2.0](.agents/skills/LICENSE), older parts [MIT](.agents/skills/LICENSE-MIT)).
