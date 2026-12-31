#!/usr/bin/env bash
# Prints one "kind|text" line for each thing that needs attention, or nothing
set -uo pipefail

# An update removes the running kernel's files. The folder can stay behind, so look
# for the kernel itself.
if [[ ! -e "/usr/lib/modules/$(uname -r)/vmlinuz" ]]; then
  echo "reboot|The kernel was updated. Restart to finish"
fi

stale="$("$HOME/.local/bin/quickshell-qt-check" 2>/dev/null)"
[[ -z "$stale" ]] || echo "quickshell|$stale"

used="$(df --output=pcent / | tr -dc 0-9)"
if [[ "$used" -ge 90 ]]; then
  echo "disk|The disk is $used% full, $(df -h --output=avail / | tail -n1 | tr -d ' ') left"
fi

# Apps fail when the session's own space is full. It lives in memory.
runtime="${XDG_RUNTIME_DIR:-/run/user/$UID}"
used="$(df --output=pcent "$runtime" | tr -dc 0-9)"
if [[ "$used" -ge 80 ]]; then
  biggest="$(find "$runtime" -xdev -type f -printf '%s %p\n' 2>/dev/null | sort -rn | head -n1)"
  echo "space|$runtime is $used% full, and apps fail when it is. The biggest file is ${biggest#* } ($(numfmt --to=iec "${biggest%% *}"))"
fi

# Parts of the desktop that should be idle. One that works for a quarter of an hour on
# end is in a loop. Other programs can have good reasons, so they are not looked at.
# Each line of the notes: pid, ticks used, when (seconds since boot), busy times in a row.
notes="$runtime/desktop-health"
now="$(cut -d. -f1 /proc/uptime)"
hz="$(getconf CLK_TCK)"
fresh=""
while read -r pid name; do
  ticks="$(sed 's/.*) //' "/proc/$pid/stat" 2>/dev/null | awk '{print $12 + $13 + $14 + $15}')"
  [[ -n "$ticks" ]] || continue
  read -r _ old_ticks old_now streak < <(grep -s "^$pid " "$notes") || { old_ticks=$ticks; old_now=$now; streak=0; }
  if ((now - old_now >= 240)); then
    if (((ticks - old_ticks) * 100 / (hz * (now - old_now)) >= 20)); then streak=$((streak + 1)); else streak=0; fi
    old_ticks=$ticks
    old_now=$now
  fi
  fresh+="$pid $old_ticks $old_now $streak"$'\n'
  if ((streak >= 3)); then
    echo "runaway|$name has kept the processor busy for over 10 minutes, which it should not"
  fi
done < <(ps -u "$UID" -o pid=,comm= | grep -E ' (quickshell|qs|hyprpaper|hypridle|hyprsunset|kdeconnectd|wireplumber|xdg-desktop-por.*)$')
printf %s "$fresh" > "$notes" 2>/dev/null || true
