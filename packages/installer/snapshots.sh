# shellcheck shell=bash
# Btrfs snapshots with Snapper, in the GRUB menu, and copies on another disk with btrbk.
# bin/.local/bin/rollback-system goes back to one. Sourced by install.sh.

BTRBK_CONF=/etc/btrbk/btrbk.conf
BTRBK_MARK="# Made by install.sh of this desktop"

# Mounted Btrfs disks other than the one with the system
backup_disks() {
  local own
  own="$(findmnt -no UUID /)"
  # Several folders can come from one disk
  findmnt -t btrfs -rno UUID,TARGET | awk -v own="$own" '$1 != own && !seen[$1]++ { print $2 }' | grep -v '\\x' || true
}

# Why a folder cannot take backups, or nothing
backup_problem() {
  [[ "$1" != off ]] || return 0
  if [[ ! "$1" =~ ^/[A-Za-z0-9._/@+-]+$ ]]; then
    echo "Use a full path without spaces, such as /mnt/backup"
  elif ! mountpoint -q "$1" 2>/dev/null; then
    echo "No disk is mounted at $1"
  elif [[ "$(findmnt -no FSTYPE "$1")" != btrfs ]]; then
    echo "The disk at $1 is not Btrfs. Snapshots can only be copied to Btrfs"
  elif [[ "$(findmnt -no UUID "$1")" == "$(findmnt -no UUID /)" ]]; then
    echo "$1 is on the disk of the system itself, so it is no backup"
  fi
}

# Looks at something only root may see. A dry run does without the password
peek() { if [[ $DRY_RUN -eq 1 ]]; then "$@" 2>/dev/null; else sudo "$@"; fi; }

can_roll_back() { "$ROOT/bin/.local/bin/rollback-system" --check >/dev/null 2>&1; }

snapshot_plan() {
  if [[ "${CHOICE[snapshots]}" == on ]]; then
    echo "- Btrfs snapshots before and after every update. The last ${CHOICE[snapshots_keep]} updates are kept"
    [[ "${CHOICE[system_timeline]}" == off ]] || echo "  The system also ${CHOICE[system_timeline]}"
    [[ $HOME_SUBVOL -eq 0 || "${CHOICE[files_timeline]}" == off ]] || echo "  Your files in /home ${CHOICE[files_timeline]}"
    [[ $HAS_GRUB -eq 0 || "${CHOICE[boot_menu]}" == off ]] || echo "  They are also in the boot menu"
    if can_roll_back; then
      echo "  rollback-system goes back to one. It leaves /home alone"
    else
      warn "Going back to a snapshot will not work here: $("$ROOT/bin/.local/bin/rollback-system" --check 2>&1 || true)"
    fi
  elif [[ "${CHOICE[snapshots]}" == keep ]]; then
    echo "- Snapshots: your own setup stays as it is"
  else
    echo "- No snapshots, so a bad update cannot be undone"
  fi
  if [[ "${CHOICE[backup]}" == off ]]; then
    echo "- No backup to another disk"
  else
    echo "- A ${CHOICE[backup_when]} backup of the system$([[ $HOME_SUBVOL -eq 0 ]] || echo " and /home") to ${CHOICE[backup]}/desktop-backups"
    local used free
    used="$(df --output=used -B1G / | tail -n 1)"
    free="$(df --output=avail -B1G "${CHOICE[backup]}" 2>/dev/null | tail -n 1)"
    [[ -d "${CHOICE[backup]}/desktop-backups" || -z "$free" || $free -ge $((used * 3 / 2)) ]] ||
      warn "That disk may be too small: $((free)) GB is free, and this one has $((used)) GB on it"
  fi
}

# make_config NAME FOLDER
make_config() {
  [[ ! -e "/etc/snapper/configs/$1" ]] || return 0
  local place="${2%/}/.snapshots"
  # An empty folder is left when a system was itself made from a snapshot
  if [[ -e "$place" ]] && ! peek btrfs subvolume show "$place" >/dev/null 2>&1; then
    run sudo rmdir "$place" || return 1
  fi
  if [[ -e "$place" ]]; then
    # Such as from archinstall: the place for them is there, but nothing uses it
    run sudo install -m640 /usr/share/snapper/config-templates/default "/etc/snapper/configs/$1"
    run sudo sed -i "s|^SUBVOLUME=.*|SUBVOLUME=\"$2\"|" "/etc/snapper/configs/$1"
    run sudo sed -i -E "s/^(SNAPPER_CONFIGS=\")(.*)\"/\1\2 $1\"/; s/=\" /=\"/" /etc/conf.d/snapper
  else
    run sudo snapper --no-dbus -c "$1" create-config "$2"
  fi
}

# timeline NAME off|daily|hourly
timeline() {
  local create=yes hours=0
  [[ "$2" != off ]] || create=no
  [[ "$2" != hourly ]] || hours=10
  run sudo snapper --no-dbus -c "$1" set-config "TIMELINE_CREATE=$create" TIMELINE_CLEANUP=yes \
    "TIMELINE_LIMIT_HOURLY=$hours" TIMELINE_LIMIT_DAILY=7 TIMELINE_LIMIT_WEEKLY=0 \
    TIMELINE_LIMIT_MONTHLY=0 TIMELINE_LIMIT_QUARTERLY=0 TIMELINE_LIMIT_YEARLY=0
}

setup_snapshots() {
  title "Snapshots"
  if [[ "${CHOICE[snapshots]}" != on ]]; then
    echo "Nothing to change."
    return 0
  fi
  local new=0
  [[ -e /etc/snapper/configs/root ]] || new=1
  make_config root / || { TODO+=("Snapshots are not set up: /.snapshots is there, but is not a subvolume"); return 0; }
  # Each update has one before and one after
  run sudo snapper --no-dbus -c root set-config NUMBER_CLEANUP=yes \
    "NUMBER_LIMIT=$((CHOICE[snapshots_keep] * 2))" "NUMBER_LIMIT_IMPORTANT=$((CHOICE[snapshots_keep] * 2))"
  timeline root "${CHOICE[system_timeline]}"
  if [[ $HOME_SUBVOL -eq 1 && "${CHOICE[files_timeline]}" != off ]]; then
    if make_config home /home; then
      timeline home "${CHOICE[files_timeline]}"
    else
      TODO+=("There are no snapshots of /home: /home/.snapshots is there, but is not a subvolume")
    fi
  elif [[ -e /etc/snapper/configs/home ]]; then
    timeline home off
  fi
  run sudo systemctl enable --now snapper-cleanup.timer snapper-timeline.timer
  [[ $new -eq 0 ]] || run sudo snapper --no-dbus -c root create -c number -d "Desktop installed"
  [[ $HAS_GRUB -eq 0 || "${CHOICE[boot_menu]}" == off ]] || setup_boot_menu
}

setup_boot_menu() {
  local cfg=/boot/grub/grub.cfg
  if ! peek test -f "$cfg"; then
    TODO+=("Snapshots are not in the boot menu, because GRUB does not keep its menu in $cfg")
    return 0
  fi
  if ! peek grep -q grub-btrfs "$cfg"; then
    run sudo cp "$cfg" "$cfg.before-desktop"
    if ! run sudo grub-mkconfig -o "$cfg"; then
      run sudo cp "$cfg.before-desktop" "$cfg"
      TODO+=("Snapshots are not in the boot menu: grub-mkconfig failed. The old menu is back")
      return 0
    fi
  fi
  run sudo systemctl enable --now grub-btrfsd.service
}

backup_config() { # the folder for the copies
  echo "$BTRBK_MARK. Changes are lost when it runs again."
  cat <<EOT
transaction_log         /var/log/btrbk.log
timestamp_format        long
snapshot_dir            .btrbk
# Only the last one stays here, to know what is new
snapshot_preserve_min   latest
snapshot_preserve       no
target_preserve_min     2d
target_preserve         7d 4w 6m

volume /
  subvolume .
    snapshot_name system
    target $1
EOT
  [[ $HOME_SUBVOL -eq 0 ]] || cat <<EOT

volume /home
  subvolume .
    snapshot_name home
    target $1
EOT
}

setup_backup() {
  title "Backup"
  local disk="${CHOICE[backup]}" ours=0 folder problem
  ! peek grep -qsF "$BTRBK_MARK" "$BTRBK_CONF" || ours=1
  if [[ "$disk" == off ]]; then
    [[ $ours -eq 0 ]] || run sudo systemctl disable --now btrbk.timer
    echo "Off."
    return 0
  fi
  if [[ $ours -eq 0 ]] && peek test -e "$BTRBK_CONF"; then
    TODO+=("The backup was not set up, because you have your own $BTRBK_CONF")
    return 0
  fi
  problem="$(backup_problem "$disk")"
  if [[ -n "$problem" ]]; then
    TODO+=("The backup was not changed. $problem")
    return 0
  fi

  folder="${disk%/}/desktop-backups/$(uname -n)"
  run sudo install -dm700 "${disk%/}/desktop-backups" "$folder"
  # A subvolume, so that rollback-system can move it to the system it goes back to
  local place
  for place in /.btrbk /home/.btrbk; do
    [[ "$place" == /.btrbk || $HOME_SUBVOL -eq 1 ]] || continue
    # Going back to a snapshot can leave empty folders
    [[ ! -d "$place" ]] || peek btrfs subvolume show "$place" >/dev/null 2>&1 ||
      run sudo find "$place" -xdev -depth -type d -empty -delete
    ! peek test -e "$place" || continue
    run sudo btrfs -q subvolume create "$place"
    run sudo chmod 700 "$place"
  done
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "dry-run: write $BTRBK_CONF and the timer"
    return 0
  fi
  backup_config "$folder" | sudo install -Dm600 /dev/stdin "$BTRBK_CONF"
  # Without the disk, the copies would fill the disk of the system
  printf '%s\n' "$BTRBK_MARK" '[Unit]' "ConditionPathIsMountPoint=$disk" |
    sudo install -Dm644 /dev/stdin /etc/systemd/system/btrbk.service.d/desktop.conf
  printf '%s\n' "$BTRBK_MARK" '[Timer]' 'OnCalendar=' "OnCalendar=${CHOICE[backup_when]}" 'Persistent=true' |
    sudo install -Dm644 /dev/stdin /etc/systemd/system/btrbk.timer.d/desktop.conf
  sudo systemctl daemon-reload
  if sudo btrbk -q dryrun; then
    sudo systemctl enable --now btrbk.timer
    [[ -n "$(sudo ls -A "$folder")" ]] || TODO+=("Make the first backup, which takes longest: sudo systemctl start btrbk")
  else
    TODO+=("The backup does not work yet. See: sudo btrbk dryrun")
  fi
}
