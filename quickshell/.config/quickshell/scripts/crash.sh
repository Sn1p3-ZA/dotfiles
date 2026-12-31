#!/usr/bin/env bash
# crash.sh PID
# What systemd recorded about a crash, fit to send to someone: the program, its package,
# the signal and the crashed thread. Leaves out the command line, names and ids.
set -uo pipefail

info="$(coredumpctl info "$1" --no-pager 2>/dev/null)" || { echo "The crash report is gone."; exit 0; }
program="$(sed -n 's/^ *Executable: //p' <<< "$info" | head -n1)"

echo "Program: $program"
echo "Package: $(pacman -Qo "$program" 2>/dev/null | sed 's/.* is owned by //' || true)"
echo "System: Arch Linux, kernel $(uname -r), Hyprland (Wayland)"
sed -n 's/^ *\(Signal: .*\)/\1/p' <<< "$info" | head -n1
# The first thread listed is the one that crashed
awk '/Stack trace of thread/ { if (seen++) exit } seen' <<< "$info" | head -n 40 | sed 's/^ *//' | c++filt 2>/dev/null |
  sed "s|$HOME|~|g; s|$(hostname 2>/dev/null || cat /etc/hostname)|this-pc|g"
