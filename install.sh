#!/usr/bin/env bash
# Installs the whole desktop on Arch Linux and symlinks this repo into $HOME.
# Safe to run more than once.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${HOME}"
BACKUP_ROOT="${HOME}/.config-backup"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/desktop-install"
SHELL_DIR="$ROOT/quickshell/.config/quickshell"
STAMP="$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
YES=0
FULL=0
DO_PACKAGES=0
DO_LINK=0
DO_SERVICES=0
DO_LOGIN=0
DO_SYSTEM=0
DO_SNAPSHOTS=0
ACTION=install
STEP="starting"
LOG=""
GPUS=()
LAPTOP=0
TODO=()
KEEPALIVE=""

# shellcheck source=packages/installer/menu.sh
source "$ROOT/packages/installer/menu.sh"
# shellcheck source=packages/installer/snapshots.sh
source "$ROOT/packages/installer/snapshots.sh"

usage() {
  cat <<'EOT'
Usage: install.sh [options]

Without options it checks this computer, opens a menu with all choices, shows
what it will do, and installs everything once you agree.

  --yes           Ask nothing
  --with LIST     Extras to install, such as gaming,vpn. "none" for no extras
  --set KEY=VALUE Any choice of the menu. Can be used more than once
  --dry-run       Print the actions without changing the system

Only a part:
  --packages      Update the system and install the packages
  --link          Move conflicting files aside, then symlink the config
  --services      Start the network, Bluetooth, login screen and so on at boot
  --login-screen  Copy the SDDM theme and select it
  --system        Copy the pacman hook, and clean the pacman cache every week
  --snapshots     Set up Btrfs snapshots and the backup
  --all           All of the above, with the menu

Afterwards:
  --update        Get the newest version of this desktop and install it
  --uninstall     Remove the symlinks and put back the files moved aside

EOT
  look_at_disks
  default_choices
  echo "Extras: $(extras | paste -sd ' ')"
  echo
  echo "Choices, with what they can be. They are remembered in $STATE/choices"
  local key
  for key in graphics keyboard login snapshots snapshots_keep system_timeline files_timeline boot_menu backup backup_when; do
    case "$key" in
      keyboard) printf '  %-16s %s\n' "$key" "such as us or de" ;;
      backup) printf '  %-16s %s\n' "$key" "off, or the folder where a Btrfs disk is mounted" ;;
      *) printf '  %-16s %s\n' "$key" "$(values "$key" | paste -sd ' ')" ;;
    esac
  done
}

# --- Small helpers ---

title() { STEP="$1"; printf '\n\e[1m%s\e[0m\n' "$1"; }
warn() { printf '\e[33m!\e[0m %s\n' "$1" >&2; }
die() { printf '\e[31m%s\e[0m\n' "$1" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

run() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'dry-run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

# ask "Question" y|n. The second one is the answer to Enter
ask() {
  local hint="[y/N]" answer
  [[ "$2" == n ]] || hint="[Y/n]"
  printf '%s %s ' "$1" "$hint" > /dev/tty
  read -r answer < /dev/tty || answer=n
  [[ "${answer:-$2}" =~ ^[Yy] ]]
}

read_list() {
  [[ -f "$1" ]] || return 0
  grep -E -v '^[[:space:]]*(#|$)' "$1" || true
}

# "# about: text" and "# enable: unit" in a package list
directive() { sed -n "s/^# $1: *//p" "$2"; }

hyprland_running() { pgrep -x -u "$(id -u)" Hyprland >/dev/null 2>&1; }
enabled() { systemctl is-enabled -q "$1" 2>/dev/null; }

on_error() {
  local code=$?
  printf '\n\e[31mStopped at: %s\e[0m\n' "$STEP" >&2
  [[ -z "$LOG" ]] || echo "Log: $LOG" >&2
  echo "Nothing is lost by running install.sh again. It continues where it can." >&2
  exit "$code"
}

on_exit() {
  [[ -z "$KEEPALIVE" ]] || kill "$KEEPALIVE" 2>/dev/null || true
}

parse_options() {
  local parts=0 name
  local -a set=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --packages) DO_PACKAGES=1; parts=1 ;;
      --link) DO_LINK=1; parts=1 ;;
      --services) DO_SERVICES=1; parts=1 ;;
      --login-screen) DO_LOGIN=1; parts=1 ;;
      --system) DO_SYSTEM=1; parts=1 ;;
      --snapshots) DO_SNAPSHOTS=1; parts=1 ;;
      --all) FULL=1 ;;
      --update) ACTION=update ;;
      --uninstall) ACTION=uninstall ;;
      --yes) YES=1 ;;
      --dry-run) DRY_RUN=1 ;;
      --with)
        [[ $# -gt 1 ]] || die "--with needs a list, such as gaming,vpn"
        shift
        for name in $(extras); do set+=("extra_$name=off"); done
        [[ "$1" == none ]] || for name in ${1//,/ }; do
          [[ -f "$ROOT/packages/extras/$name.txt" ]] || die "There is no extra called \"$name\". See install.sh --help"
          set+=("extra_$name=on")
        done
        ;;
      --set)
        [[ "${2:-}" == *=* ]] || die "--set needs a choice, such as snapshots=off"
        shift
        set+=("$1")
        ;;
      -h | --help) usage; exit 0 ;;
      *) usage >&2; die "Unknown option: $1" ;;
    esac
    shift
  done
  [[ $parts -eq 1 ]] || FULL=1
  if [[ $FULL -eq 1 ]]; then
    DO_PACKAGES=1 DO_LINK=1 DO_SERVICES=1 DO_LOGIN=1 DO_SYSTEM=1 DO_SNAPSHOTS=1
  fi
  look_at_disks
  default_choices
  load_choices
  # Choosing how snapshots work means wanting them
  if [[ $HAS_BTRFS -eq 1 && " ${set[*]}" =~ \ (snapshots_keep|system_timeline|files_timeline|boot_menu)= ]]; then
    CHOICE[snapshots]=on
  fi
  for name in "${set[@]}"; do
    set_choice "${name%%=*}" "${name#*=}"
  done
}

# --- What this computer is ---

check_computer() {
  [[ $EUID -ne 0 ]] || die "Run this as your own user, not as root. It asks for sudo when needed."
  have pacman || die "This only works on Arch Linux."
  have sudo || die "sudo is missing. As root: pacman -S sudo, and give your user the right to use it."
  [[ -f /etc/arch-release ]] || warn "This is not plain Arch Linux, so some packages may not match."
  [[ "$(uname -m)" == x86_64 ]] || die "This needs a 64-bit Intel or AMD processor."

  if [[ $DO_PACKAGES -eq 1 ]]; then
    curl -fsS --max-time 15 -o /dev/null https://archlinux.org || die "There is no internet connection."
    local free
    free=$(($(df --output=avail / | tail -n 1) / 1048576))
    [[ $free -ge 12 ]] || die "Only $free GB is free on /. This needs at least 12 GB."
  fi

  local file card
  for file in /sys/class/drm/card*/device/vendor; do
    [[ -r "$file" ]] || continue
    case "$(< "$file")" in
      0x1002) card=amd ;;
      0x8086) card=intel ;;
      0x10de) card=nvidia ;;
      *) card=other ;;
    esac
    [[ " ${GPUS[*]} " == *" $card "* ]] || GPUS+=("$card")
  done
  [[ ${#GPUS[@]} -gt 0 ]] || GPUS=(other)

  for file in /sys/class/power_supply/*/type; do
    [[ -r "$file" && "$(< "$file")" == Battery ]] || continue
    # Mice and headsets have batteries too
    [[ "$(cat "${file%type}scope" 2>/dev/null)" == Device ]] || LAPTOP=1
  done
}

# The open driver is the only one in the repositories, and does not know older cards
nvidia_supported() {
  local id
  for id in /sys/class/drm/card*/device; do
    [[ "$(cat "$id/vendor" 2>/dev/null)" == 0x10de ]] || continue
    [[ $(($(< "$id/device"))) -ge $((0x1e00)) ]] || return 1
  done
}

# --- Packages ---

PACMAN_PKGS=()
AUR_PKGS=()

add_list() {
  local name
  while IFS= read -r name; do
    case "$name" in
      aur/*) AUR_PKGS+=("${name#aur/}") ;;
      multilib/*) ! has_extra gaming || PACMAN_PKGS+=("${name#multilib/}") ;;
      *) PACMAN_PKGS+=("$name") ;;
    esac
  done < <(read_list "$1")
}

btrfs_lists() {
  if [[ "${CHOICE[snapshots]}" == on ]]; then
    add_list "$ROOT/packages/btrfs/snapshots.txt"
    [[ $HAS_GRUB -eq 0 || "${CHOICE[boot_menu]}" == off ]] || add_list "$ROOT/packages/btrfs/boot-menu.txt"
  fi
  [[ "${CHOICE[backup]}" == off ]] || add_list "$ROOT/packages/btrfs/backup.txt"
}

# With only --snapshots, the packages for it may not be there yet
snapshot_packages() {
  local -a wanted=()
  PACMAN_PKGS=()
  btrfs_lists
  mapfile -t wanted < <(missing "${PACMAN_PKGS[@]}")
  [[ ${#wanted[@]} -eq 0 || $DO_PACKAGES -eq 1 ]] || run sudo pacman -S --needed --noconfirm "${wanted[@]}"
}

collect_packages() {
  PACMAN_PKGS=()
  AUR_PKGS=()
  add_list "$ROOT/packages/pacman.txt"
  local name
  while IFS= read -r name; do AUR_PKGS+=("$name"); done < <(read_list "$ROOT/packages/aur.txt")

  local gpu base
  for gpu in "${GPUS[@]}"; do
    [[ "${CHOICE[graphics]}" == auto ]] || break
    if [[ "$gpu" == nvidia ]]; then
      if pacman -Qq 2>/dev/null | grep -qE '^nvidia.*(utils|dkms)'; then
        continue # a driver was chosen already
      elif ! nvidia_supported; then
        add_list "$ROOT/packages/gpu/other.txt"
        TODO+=("This NVIDIA card is too old for the current driver, so it uses the slower free one. The AUR has older NVIDIA drivers")
        continue
      fi
      for base in /usr/lib/modules/*/pkgbase; do
        [[ ! -r "$base" ]] || PACMAN_PKGS+=("$(< "$base")-headers")
      done
    fi
    add_list "$ROOT/packages/gpu/$gpu.txt"
  done
  [[ $LAPTOP -eq 0 ]] || add_list "$ROOT/packages/laptop.txt"
  for name in $(chosen_extras); do
    add_list "$ROOT/packages/extras/$name.txt"
  done
  btrfs_lists
  mapfile -t PACMAN_PKGS < <(printf '%s\n' "${PACMAN_PKGS[@]}" | sort -u)
}

missing() { [[ $# -eq 0 ]] || pacman -T "$@" || true; }

multilib_on() { pacman-conf --repo-list | grep -qx multilib; }

install_packages() {
  title "Packages"
  if has_extra gaming && ! multilib_on; then
    run sudo cp /etc/pacman.conf "/etc/pacman.conf.before-desktop-$STAMP"
    run sudo sed -i '/^#\[multilib\]$/,/^#Include/ s/^#//' /etc/pacman.conf
    [[ $DRY_RUN -eq 1 ]] || multilib_on || die "Could not turn on the multilib repository in /etc/pacman.conf"
  fi
  # Some images come without keys, and an old install does not know the newest ones
  if [[ $DRY_RUN -eq 0 ]] && ! sudo pacman-key --list-keys 2>/dev/null | grep -q '^pub'; then
    run sudo pacman-key --init
    run sudo pacman-key --populate
  fi
  run sudo pacman -Sy --needed --noconfirm archlinux-keyring
  # Installing without updating can leave a system that does not fit together
  run sudo pacman -Syu --needed --noconfirm "${PACMAN_PKGS[@]}"

  install_aur

  # Arch sometimes ships a new Qt before it has built Quickshell for it
  if [[ $DRY_RUN -eq 0 && -n "$("$ROOT/bin/.local/bin/quickshell-qt-check")" ]]; then
    title "Quickshell, for the newest Qt"
    "$ROOT/bin/.local/bin/rebuild-quickshell" --yes || TODO+=("Quickshell does not fit the installed Qt. Run rebuild-quickshell")
  fi
}

install_aur() {
  local -a wanted=()
  mapfile -t wanted < <(missing "${AUR_PKGS[@]}")
  [[ ${#wanted[@]} -gt 0 ]] || return 0

  local helper=""
  if have paru; then helper=paru; elif have yay; then helper=yay; fi
  if [[ -z "$helper" ]]; then
    title "paru, for packages from the AUR"
    if [[ $DRY_RUN -eq 1 ]]; then
      echo "dry-run: build and install paru from https://aur.archlinux.org/paru.git"
    else
      build_paru
    fi
    helper=paru
  fi
  title "AUR packages"
  local name
  # One at a time: the desktop also works when one of these fails
  for name in "${wanted[@]}"; do
    run "$helper" -S --needed --noconfirm "$name" ||
      TODO+=("$name was not installed. Try again with: $helper -S $name")
  done
}

build_paru() {
  local folder
  mkdir -p "$HOME/.cache"
  folder="$(mktemp -d "$HOME/.cache/paru-build-XXXXXX")"
  git clone --quiet --depth 1 https://aur.archlinux.org/paru.git "$folder/paru"
  (cd "$folder/paru" && makepkg -si --rmdeps --needed --noconfirm)
  rm -rf -- "$folder"
}

# --- Links ---

package_names() {
  local path name
  for path in "$ROOT"/*/; do
    name="$(basename "$path")"
    # packages/ is the install list. file: is a Quickshell path glitch, not a package.
    [[ "$name" == "packages" || "$name" == "file:" ]] && continue
    printf '%s\n' "$name"
  done
}

# Moves something in $HOME to the backup folder, and remembers that for --uninstall
set_aside() {
  local dest="$1" bak="$BACKUP_ROOT/$STAMP/${1#"$TARGET"/}"
  echo "backup: $dest -> $bak"
  [[ "$DRY_RUN" -eq 0 ]] || return 0
  mkdir -p "$(dirname "$bak")" "$STATE"
  mv "$dest" "$bak"
  grep -qxF "$STAMP" "$STATE/backups" 2>/dev/null || echo "$STAMP" >> "$STATE/backups"
}

# Move a real file, or a symlink that points somewhere else, out of the way.
# Paths that already resolve to the file inside this repo are left alone.
# Real directories are left alone so Stow can place links inside them.
backup_conflicts() {
  local pkg="$1" src dest current
  while IFS= read -r -d '' src; do
    dest="$TARGET/${src#"$ROOT/$pkg"/}"
    [[ -e "$dest" || -L "$dest" ]] || continue
    current="$(readlink -f "$dest" 2>/dev/null || true)"
    [[ "$current" != "$(readlink -f "$src")" ]] || continue
    [[ ! (-d "$dest" && ! -L "$dest" && -d "$src") ]] || continue
    set_aside "$dest"
  done < <(find "$ROOT/$pkg" -mindepth 1 -print0)
}

# The files Quickshell writes for other apps, as paths in $HOME
generated_files() {
  awk -F'"' '/^ *output: /{print $2}' "$SHELL_DIR/modules/theme/AppThemes.qml" | while IFS= read -r output; do
    realpath -ms "$TARGET/.config/$output"
  done
}

# Made by Quickshell, empty as starter_files makes it, or inside this repo
is_ours() {
  [[ ! -s "$1" || "$(readlink -f "$1")" == "$ROOT"/* ]] || head -n 5 "$1" | grep -q "Generated by Quickshell"
}

# Quickshell would overwrite these without asking
backup_generated() {
  local file
  while IFS= read -r file; do
    [[ -f "$file" ]] || continue
    is_ours "$file" || set_aside "$file"
  done < <(generated_files)
}

link_packages() {
  title "Config"
  have stow || [[ $DRY_RUN -eq 1 ]] || die "stow is not installed. Run install.sh --packages first."

  local -a pkgs=()
  mapfile -t pkgs < <(package_names)

  # Without these, Stow would link the whole folder, and other apps would save their
  # own files in this repo
  run mkdir -p "$TARGET"/.config/{systemd/user,menus,fontconfig/conf.d,gtk-3.0,gtk-4.0,wofi} \
    "$TARGET"/.local/{bin,share,state} "$TARGET/Pictures/Wallpapers"

  # Hyprland writes a generated hyprland.lua the moment ~/.config/hypr disappears, so
  # that package is never unlinked while it runs. backup_conflicts moves the file aside.
  local pkg
  for pkg in "${pkgs[@]}"; do
    backup_conflicts "$pkg"
  done
  backup_generated

  if hyprland_running; then
    local -a others=()
    for pkg in "${pkgs[@]}"; do
      [[ "$pkg" == hypr ]] || others+=("$pkg")
    done
    run stow --dir="$ROOT" --target="$TARGET" hypr
    run stow --restow --dir="$ROOT" --target="$TARGET" "${others[@]}"
  else
    run stow --restow --dir="$ROOT" --target="$TARGET" "${pkgs[@]}"
  fi

  # The old format. Only after the new one is there, or Hyprland would write its own
  local old="$TARGET/.config/hypr/hyprland.conf"
  [[ ! -e "$old" && ! -L "$old" ]] || set_aside "$old"

  starter_files
  keyboard_layout
  run "$ROOT/bin/.local/bin/webapp" sync
  run git -C "$ROOT" config core.hooksPath .githooks
  kde_settings
}

# Files git ignores that must exist before the shell first runs. It generates the rest.
starter_files() {
  local lock="$TARGET/.config/hypr/hyprlock-theme.conf"
  local commands="$TARGET/.config/quickshell/commands.json"
  # hyprlock refuses to start when a file it includes is missing
  [[ -e "$lock" ]] || run touch "$lock"
  [[ -e "$commands" ]] || run cp "$SHELL_DIR/commands.example.json" "$commands"
}

# The first settings of the shell. Everything else in it starts with the defaults
keyboard_layout() {
  local layout="${CHOICE[keyboard]}"
  [[ $KEYBOARD_FREE -eq 1 && "$layout" != us ]] || return 0
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "dry-run: set the keyboard to $layout"
  else
    printf '{\n    "input": {\n        "layout": "%s"\n    }\n}\n' "$layout" > "$TARGET/.config/quickshell/settings.json"
  fi
  # Also on the login screen, or a password may not fit
  run sudo localectl --no-convert set-x11-keymap "$layout"
}

# KDE apps write to these files themselves, so set single keys instead of linking them.
kde_settings() {
  have kwriteconfig6 || return 0
  run kwriteconfig6 --file kdeglobals --group UiSettings --key ColorScheme Desktop
  run kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  run kwriteconfig6 --file kdeglobals --group Icons --key Theme breeze-dark
  run kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
  # On a new machine Quickshell makes the colours, and then runs this itself
  [[ ! -e "$TARGET/.local/share/color-schemes/Desktop.colors" ]] || run "$SHELL_DIR/scripts/kde-colors.py"
  run xdg-mime default org.kde.dolphin.desktop inode/directory
  run kbuildsycoca6
}

# --- Services ---

# What else handles the network now. Two at once disconnect each other
other_networks() {
  local unit
  for unit in systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service dhcpcd.service iwd.service; do
    [[ "$unit" != iwd.service ]] || ! grep -rqs '^wifi.backend *= *iwd' /etc/NetworkManager || continue
    ! enabled "$unit" || printf '%s\n' "$unit"
  done
}

other_login_screen() {
  local current
  current="$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)")"
  [[ -z "$current" || "$current" == sddm.service || "$current" == display-manager.service ]] || echo "$current"
}

# Nothing is started or stopped now: that could end this session or its connection
enable_services() {
  title "Services, from the next start"
  local -a others=() units=(NetworkManager.service bluetooth.service)
  local name unit wifi
  [[ $LAPTOP -eq 0 ]] || units+=(power-profiles-daemon.service)
  for name in $(chosen_extras); do
    while IFS= read -r unit; do units+=("$unit"); done < <(directive enable "$ROOT/packages/extras/$name.txt")
  done
  for unit in "${units[@]}"; do
    run sudo systemctl enable "$unit" || TODO+=("$unit was not turned on")
  done

  mapfile -t others < <(other_networks)
  if [[ ${#others[@]} -gt 0 ]]; then
    run sudo systemctl disable "${others[@]}"
    wifi="$(find /sys/class/net/*/ -maxdepth 1 -name wireless 2>/dev/null)"
    [[ -z "$wifi" ]] || TODO+=("Choose your Wi-Fi network again after the restart, in the right menu (Super+A)")
  fi

  # --force takes the place of another login screen
  if [[ "${CHOICE[login]}" == on ]]; then
    run sudo systemctl enable --force sddm.service
    [[ "$(systemctl get-default)" == graphical.target ]] || run sudo systemctl set-default graphical.target
  fi

  # archinstall's Hyprland profile brings it. It would take the notifications when the shell restarts
  if pacman -Qq dunst >/dev/null 2>&1 && [[ "$(systemctl --user is-enabled dunst.service 2>/dev/null)" != masked ]]; then
    TODO+=("Dunst can take over the notifications of this desktop. Turn it off with: systemctl --user mask --now dunst")
  fi

  if systemctl --user show-environment >/dev/null 2>&1; then
    run systemctl --user daemon-reload
    run systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service hyprsunset.service desktop-doctor.timer
    ! hyprland_running || run systemctl --user start hyprsunset.service desktop-doctor.timer
  else
    TODO+=("After logging in: $ROOT/install.sh --services")
  fi
}

# --- Outside $HOME ---

# Copied, not linked: SDDM runs as its own user and cannot read $HOME.
install_login_screen() {
  [[ "${CHOICE[login]}" == on ]] || return 0
  title "Login screen"
  if [[ ! -d /usr/share/sddm && $DRY_RUN -eq 0 ]]; then
    warn "SDDM is not installed, so the login screen theme was skipped."
    return 0
  fi
  run sudo install -Dm644 -t /usr/share/sddm/themes/desktop "$ROOT"/packages/sddm/desktop/*
  run sudo install -Dm644 "$ROOT/packages/sddm/desktop.conf" /etc/sddm.conf.d/desktop.conf
}

# Copied, not linked: pacman runs hooks as root, so the file must belong to root.
install_system() {
  title "System"
  run sudo install -Dm755 -t /usr/local/lib/desktop "$ROOT/bin/.local/bin/quickshell-qt-check"
  run sudo install -Dm644 -t /etc/pacman.d/hooks "$ROOT/packages/pacman-hooks/quickshell-qt.hook"
  run sudo systemctl enable --now paccache.timer
}

# --- The whole thing ---

show_plan() {
  local -a new=() new_aur=() others=()
  local login
  mapfile -t new < <(missing "${PACMAN_PKGS[@]}")
  mapfile -t new_aur < <(missing "${AUR_PKGS[@]}")
  mapfile -t others < <(other_networks)
  login="$(other_login_screen)"
  title "This will happen"
  echo "- Graphics: $(shown graphics)$([[ $LAPTOP -eq 0 ]] || echo ". This is a laptop")"
  echo "- Extras: $(chosen_extras | paste -sd ' ' | sed 's/^$/none/')"
  [[ $KEYBOARD_FREE -eq 0 ]] || echo "- Keyboard: ${CHOICE[keyboard]}"
  echo "- Update the system, and install ${#new[@]} packages from Arch and ${#new_aur[@]} from the AUR"
  [[ ${#new_aur[@]} -eq 0 ]] || echo "  The AUR is made by users, not checked by Arch: ${new_aur[*]}"
  echo "- Link the config into $TARGET. Files in the way move to $BACKUP_ROOT/$STAMP"
  echo "- From the next start: NetworkManager and Bluetooth$([[ "${CHOICE[login]}" == off ]] || echo ", and the SDDM login screen")"
  [[ ${#others[@]} -eq 0 ]] || echo "  These stop handling the network: ${others[*]}. Set a fixed address again in NetworkManager"
  [[ -z "$login" || "${CHOICE[login]}" == off ]] || echo "  SDDM takes the place of $login"
  snapshot_plan
  echo "- Keep this folder where it is, because the desktop runs from it: $ROOT"
}

start_log() {
  [[ $DRY_RUN -eq 0 ]] || return 0
  mkdir -p "$STATE"
  LOG="$STATE/$STAMP.log"
  exec > >(tee -a "$LOG") 2>&1
}

start_sudo() {
  [[ $DRY_RUN -eq 0 ]] || return 0
  sudo -v || die "This needs sudo."
  # Building packages can take longer than sudo remembers
  (while kill -0 $$ 2>/dev/null; do sudo -n -v 2>/dev/null || true; sleep 50; done) >/dev/null 2>&1 &
  KEEPALIVE=$!
}

finish() {
  title "Checks"
  local problems=0
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "Skipped in a dry run."
    return 0
  fi
  Hyprland --verify-config >/dev/null 2>&1 || { warn "Hyprland does not accept the config. See: Hyprland --verify-config"; problems=1; }
  if hyprland_running; then
    "$ROOT/bin/.local/bin/desktop-doctor" || problems=1
  else
    "$ROOT/bin/.local/bin/desktop-doctor" --before-login || problems=1
  fi

  title "Still to do"
  [[ ${#TODO[@]} -eq 0 ]] || printf -- '- %s\n' "${TODO[@]}"
  echo "- Put pictures in ~/Pictures/Wallpapers"
  echo "- In Settings: your town, AI, cloud storage and monitors"
  ! has_extra vpn || echo "- Sign in to Tailscale or NetBird in the right menu (Super+A)"
  [[ "${CHOICE[snapshots]}" == off ]] || ! can_roll_back || echo "- After a bad update: rollback-system"
  [[ "${CHOICE[login]}" == on ]] || echo "- Start the desktop with: start-hyprland"
  echo "- Super+/ shows all keys, and Super+P finds everything"
  echo
  if [[ $problems -eq 0 ]]; then echo "Installed. Log: $LOG"; else echo "Installed, with the problems above. Log: $LOG"; fi

  if ! hyprland_running; then
    if [[ $YES -eq 0 ]] && ask "Restart now, into the new desktop?" y; then
      systemctl reboot
    else
      echo "Restart the computer to start the desktop."
    fi
  fi
}

do_install() {
  check_computer
  local answer asking=0
  if [[ $FULL -eq 1 && $YES -eq 0 ]]; then
    if { : > /dev/tty; } 2>/dev/null; then
      asking=1
    elif [[ $DRY_RUN -eq 0 ]]; then
      die "There is nobody to ask here. Use --yes to install without questions."
    fi
  fi
  while true; do
    [[ $asking -eq 0 ]] || run_menu
    TODO=()
    collect_packages
    [[ $FULL -eq 0 ]] || show_plan
    [[ $asking -eq 1 ]] || break
    tty '\nStart? Enter for yes, b to go back to the menu, n to stop: '
    read -r answer < /dev/tty || answer=n
    case "$answer" in
      '' | [Yy]*) break ;;
      [Bb]*) ;;
      *) echo "Nothing was changed."; exit 0 ;;
    esac
  done

  start_log
  trap on_error ERR
  [[ $((DO_PACKAGES + DO_SERVICES + DO_LOGIN + DO_SYSTEM + DO_SNAPSHOTS)) -eq 0 ]] || start_sudo
  save_choices
  [[ $DO_PACKAGES -eq 0 ]] || install_packages
  [[ $DO_LINK -eq 0 ]] || link_packages
  [[ $DO_SERVICES -eq 0 ]] || enable_services
  [[ $DO_LOGIN -eq 0 ]] || install_login_screen
  [[ $DO_SYSTEM -eq 0 ]] || install_system
  if [[ $DO_SNAPSHOTS -eq 1 && $HAS_BTRFS -eq 1 ]]; then
    snapshot_packages
    setup_snapshots
    setup_backup
  fi
  if hyprland_running && have hyprctl; then
    run hyprctl reload || true
  fi
  if [[ $FULL -eq 1 ]]; then
    finish
  elif [[ ${#TODO[@]} -gt 0 ]]; then
    printf -- '- %s\n' "${TODO[@]}"
  fi
}

do_update() {
  local old changed
  changed="$(git -C "$ROOT" status --porcelain --untracked-files=no)"
  if [[ -n "$changed" ]]; then
    echo "$changed"
    die "You changed these files of the desktop itself. Commit or undo that first, so the update cannot damage them."
  fi
  old="$(git -C "$ROOT" rev-parse HEAD)"
  git -C "$ROOT" fetch --quiet || die "Could not get the newest version."
  if [[ $DRY_RUN -eq 1 ]]; then
    git -C "$ROOT" log --oneline 'HEAD..@{upstream}'
    return 0
  fi
  git -C "$ROOT" merge --quiet --ff-only '@{upstream}' ||
    die "Your copy has commits of its own, so it cannot be updated by itself. Use git pull --rebase."
  if [[ "$(git -C "$ROOT" rev-parse HEAD)" == "$old" ]]; then
    echo "This is the newest version."
    return 0
  fi
  git -C "$ROOT" --no-pager log --oneline "$old..HEAD"
  # The new version of this script does the rest
  exec "$ROOT/install.sh" --packages --link --services --login-screen --system --snapshots
}

do_uninstall() {
  [[ $EUID -ne 0 ]] || die "Run this as your own user, not as root."
  have stow || die "stow is not installed, and is needed to remove the links."
  echo "This removes the links of this desktop, its login screen theme and pacman hook, and puts"
  echo "back the files install.sh moved aside. Packages, services, snapshots and $ROOT stay."
  ! hyprland_running || echo "Hyprland is running, and will go back to its own default config."
  [[ $YES -eq 1 || $DRY_RUN -eq 1 ]] || ask "Continue?" n || exit 0
  trap on_error ERR
  STEP="removing"

  local unit file stamp
  local -a pkgs=()
  # Their files are about to go
  while read -r unit _; do
    [[ -z "$unit" ]] || run systemctl --user disable --now "$unit"
  done < <(systemctl --user list-unit-files --state=enabled --no-legend 'desktop-doctor.timer' 'cloud-*' 2>/dev/null)
  mapfile -t pkgs < <(package_names)
  run stow --delete --dir="$ROOT" --target="$TARGET" "${pkgs[@]}"
  while IFS= read -r file; do
    if [[ -f "$file" && "$(readlink -f "$file")" != "$ROOT"/* ]] && is_ours "$file"; then
      run rm -- "$file"
    fi
  done < <(generated_files)

  # The oldest first: that is what was there before this desktop
  while IFS= read -r stamp; do
    [[ -d "$BACKUP_ROOT/$stamp" ]] || continue
    echo "Putting back $BACKUP_ROOT/$stamp"
    run cp -a --update=none "$BACKUP_ROOT/$stamp/." "$TARGET/"
  done < <(cat "$STATE/backups" 2>/dev/null)

  run sudo rm -f /etc/sddm.conf.d/desktop.conf /etc/pacman.d/hooks/quickshell-qt.hook /usr/local/lib/desktop/quickshell-qt-check
  run sudo rm -rf /usr/share/sddm/themes/desktop
  echo "Done. The backups are still in $BACKUP_ROOT, and your settings in $ROOT."
}

main() {
  shopt -s nullglob
  parse_options "$@"
  trap on_exit EXIT
  case "$ACTION" in
    install) do_install ;;
    update) do_update ;;
    uninstall) do_uninstall ;;
  esac
}

# On one line, so that an update can replace this file while it runs
main "$@"; exit
