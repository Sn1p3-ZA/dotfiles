# shellcheck shell=bash
# What the user can choose, the menu for it, and where it is remembered.
# Sourced by install.sh.

declare -A CHOICE=()
declare -A LABEL=(
  [graphics]="Graphics driver"
  [keyboard]="Keyboard layout"
  [login]="Login screen (SDDM)"
  [snapshots]="Snapshots around updates"
  [snapshots_keep]="  Updates to keep"
  [system_timeline]="  More of the system"
  [files_timeline]="  Of your files in /home"
  [boot_menu]="  Start one from the boot menu"
  [backup]="Backup to another disk"
  [backup_when]="  How often"
)
declare -A HELP=(
  [graphics]="Drivers for the graphics card that was found"
  [keyboard]="Such as us, gb, de or fr. Space to type it"
  [login]="Off leaves your own login screen. Then start the desktop with: start-hyprland"
  [snapshots]="Lets rollback-system undo a bad update. Uses little space at first"
  [snapshots_keep]="Older ones are removed. More need more space"
  [system_timeline]="Also when there is no update. Kept: 7 days, and with hourly 10 hours too"
  [files_timeline]="To get deleted files back. Deleted files use space until these are gone"
  [boot_menu]="For when an update stops the computer from starting"
  [backup]="Needs a mounted Btrfs disk. Snapshots alone do not help when a disk breaks"
  [backup_when]="Kept: 7 days, 4 weeks and 6 months. Skipped while the disk is not there"
)
MENU=()

HAS_BTRFS=0
HAS_GRUB=0
HAS_SNAPPER=0  # set up before, by the user
HOME_SUBVOL=0
KEYBOARD_FREE=0

look_at_disks() {
  [[ "$(findmnt -no FSTYPE /)" != btrfs ]] || HAS_BTRFS=1
  ! have grub-mkconfig || HAS_GRUB=1
  [[ ! -e /etc/snapper/configs/root ]] || HAS_SNAPPER=1
  if [[ "$(findmnt -no FSTYPE /home)" == btrfs ]]; then HOME_SUBVOL=1; fi
  # Afterwards the keyboard is changed in Settings
  [[ -e "$TARGET/.config/quickshell/settings.json" ]] || KEYBOARD_FREE=1
}

extras() {
  local file
  for file in "$ROOT"/packages/extras/*.txt; do basename "$file" .txt; done
}
has_extra() { [[ "${CHOICE[extra_$1]:-off}" == on ]]; }
chosen_extras() {
  local name
  for name in $(extras); do ! has_extra "$name" || echo "$name"; done
}

default_choices() {
  local name layout
  for name in $(extras); do
    CHOICE[extra_$name]=off
    LABEL[extra_$name]="Install: $name"
    HELP[extra_$name]="$(directive about "$ROOT/packages/extras/$name.txt")"
  done
  layout="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: *//p')"
  [[ "$layout" =~ ^[a-z,]+$ ]] || layout=us
  CHOICE[graphics]=auto
  CHOICE[keyboard]="$layout"
  CHOICE[login]=on
  CHOICE[snapshots]=on
  [[ $HAS_SNAPPER -eq 0 ]] || CHOICE[snapshots]=keep
  [[ $HAS_BTRFS -eq 1 ]] || CHOICE[snapshots]=off
  CHOICE[snapshots_keep]=10
  CHOICE[system_timeline]=off
  CHOICE[files_timeline]=off
  CHOICE[boot_menu]=on
  CHOICE[backup]=off
  CHOICE[backup_when]=daily
}

# set_choice KEY VALUE. Fails with a message when it cannot be
set_choice() {
  local problem
  [[ -n "${LABEL[$1]:-}" ]] || die "There is no choice called \"$1\". See install.sh --help"
  case "$1" in
    keyboard)
      [[ "$2" =~ ^[a-z]+(,[a-z]+)*$ ]] || die "\"$2\" is not a keyboard layout, such as us or de"
      ;;
    backup)
      problem="$(backup_problem "$2")"
      [[ -z "$problem" ]] || die "$problem"
      ;;
    snapshots_keep) [[ "$2" =~ ^[1-9][0-9]?$ ]] || die "snapshots_keep is a number from 1 to 99" ;;
    *) values "$1" | grep -qxF -- "$2" || die "$1 can be: $(values "$1" | paste -sd ' ')" ;;
  esac
  CHOICE[$1]="$2"
}

load_choices() {
  local key value
  [[ -f "$STATE/choices" ]] || return 0
  while IFS='=' read -r key value; do
    # A disk can be away for now, so a backup is not checked here
    if [[ "$key" == backup && "$value" == /* ]]; then
      CHOICE[backup]="$value"
    elif [[ -n "$key" && -n "${LABEL[$key]:-}" ]]; then
      (set_choice "$key" "$value") 2>/dev/null && CHOICE[$key]="$value"
    fi
  done < "$STATE/choices" || true
}

save_choices() {
  [[ $DRY_RUN -eq 0 ]] || return 0
  local key
  mkdir -p "$STATE"
  for key in "${!CHOICE[@]}"; do
    printf '%s=%s\n' "$key" "${CHOICE[$key]}"
  done | sort > "$STATE/choices"
}

values() {
  case "$1" in
    graphics) printf '%s\n' auto none ;;
    snapshots)
      [[ $HAS_SNAPPER -eq 0 ]] || echo keep
      [[ $HAS_BTRFS -eq 0 ]] || echo on
      echo off
      ;;
    snapshots_keep) printf '%s\n' 5 10 25 50 ;;
    system_timeline | files_timeline) printf '%s\n' off daily hourly ;;
    backup)
      echo off
      backup_disks
      echo other
      ;;
    backup_when) printf '%s\n' daily weekly ;;
    *) printf '%s\n' on off ;;
  esac
}

shown() {
  case "$1=${CHOICE[$1]}" in
    graphics=auto) echo "${GPUS[*]}" ;;
    graphics=none) echo "leave as it is" ;;
    snapshots=keep) echo "leave as they are now" ;;
    snapshots=off) [[ $HAS_BTRFS -eq 1 ]] && echo off || echo "off, needs Btrfs" ;;
    *) echo "${CHOICE[$1]}" ;;
  esac
}

# Only what matters on this computer, with these choices
build_menu() {
  local name
  MENU=()
  for name in $(extras); do MENU+=("extra_$name"); done
  MENU+=(graphics)
  [[ $KEYBOARD_FREE -eq 0 ]] || MENU+=(keyboard)
  MENU+=(login)
  if [[ $HAS_BTRFS -eq 1 ]]; then
    MENU+=(snapshots)
    if [[ "${CHOICE[snapshots]}" == on ]]; then
      MENU+=(snapshots_keep system_timeline)
      [[ $HOME_SUBVOL -eq 0 ]] || MENU+=(files_timeline)
      [[ $HAS_GRUB -eq 0 ]] || MENU+=(boot_menu)
    fi
    MENU+=(backup)
    [[ "${CHOICE[backup]}" == off ]] || MENU+=(backup_when)
  fi
}

tty() { printf "$@" > /dev/tty; }

type_choice() { # key, question
  local text problem
  tty '\e[?25h\n\n%s: ' "$2"
  read -r text < /dev/tty || true
  tty '\e[?25l'
  [[ -n "$text" ]] || return 0
  problem="$(set_choice "$1" "$text" 2>&1)" || { tty '%s\nPress a key ' "$problem"; read -rsn1 < /dev/tty || true; return 0; }
  set_choice "$1" "$text"
}

step_choice() { # key, 1 or -1
  local -a all=()
  local i at=0
  [[ "$1" != keyboard ]] || { type_choice keyboard "Keyboard layout"; return 0; }
  mapfile -t all < <(values "$1")
  for i in "${!all[@]}"; do [[ "${all[$i]}" != "${CHOICE[$1]}" ]] || at=$i; done
  at=$(((at + $2 + ${#all[@]}) % ${#all[@]}))
  if [[ "$1" == backup && "${all[$at]}" == other ]]; then
    CHOICE[backup]=off
    type_choice backup "Folder where the backup disk is mounted"
  else
    CHOICE[$1]="${all[$at]}"
  fi
}

run_menu() {
  local at=0 key rest i name
  trap 'printf "\e[?25h\e[?1049l" > /dev/tty' EXIT
  tty '\e[?1049h\e[?25l'
  while true; do
    build_menu
    [[ $at -le ${#MENU[@]} ]] || at=${#MENU[@]}
    tty '\e[H\e[J\e[1mSet up your desktop\e[0m\n\e[2mUp and down to move, Space to change, Enter for the overview, q to stop\e[0m\n\n'
    for i in "${!MENU[@]}"; do
      name="${MENU[$i]}"
      [[ $i -eq $at ]] && tty '\e[7m'
      tty ' %-32s %-40s\e[0m\n' "${LABEL[$name]}" "$(shown "$name")"
    done
    [[ $at -eq ${#MENU[@]} ]] && tty '\e[7m'
    tty ' %-73s\e[0m\n\n' "Continue to the overview"
    [[ $at -eq ${#MENU[@]} ]] || tty '\e[2m%s\e[0m' "${HELP[${MENU[$at]}]}"

    IFS= read -rsn1 key < /dev/tty || key=q
    if [[ "$key" == $'\e' ]]; then
      rest=""
      IFS= read -rsn2 -t 0.1 rest < /dev/tty || true
      key="esc$rest"
    fi
    case "$key" in
      'esc[A' | 'escOA' | k) at=$(((at + ${#MENU[@]}) % (${#MENU[@]} + 1))) ;;
      'esc[B' | 'escOB' | j) at=$(((at + 1) % (${#MENU[@]} + 1))) ;;
      'esc[C' | 'escOC' | ' ') [[ $at -eq ${#MENU[@]} ]] || step_choice "${MENU[$at]}" 1 ;;
      'esc[D' | 'escOD') [[ $at -eq ${#MENU[@]} ]] || step_choice "${MENU[$at]}" -1 ;;
      '') break ;;
      q) tty '\e[?25h\e[?1049l'; trap on_exit EXIT; echo "Nothing was changed."; exit 0 ;;
    esac
  done
  tty '\e[?25h\e[?1049l'
  trap on_exit EXIT
}
