#!/usr/bin/env bash
# app-sound.sh STREAM:PID...
# Prints the class of the active window, then the streams that belong to its app: those
# of the same process, one it started, or the one that started it.
set -uo pipefail

read -r window class < <(hyprctl activewindow -j | jq -r '"\(.pid // 0) \(.class // "")"')
echo "$class"
[[ "$window" -gt 1 ]] || exit 0

parents() { # a process and everything above it
  local pid="$1"
  while [[ "$pid" -gt 1 ]]; do
    echo "$pid"
    pid="$(sed -n 's/^PPid:\t//p' "/proc/$pid/status" 2>/dev/null)"
    [[ -n "$pid" ]] || break
  done
}

# Apps that talk to PipeWire themselves don't put their process on the stream, but
# PipeWire knows who connected
declare -A connected
for pair in "$@"; do
  if [[ "$pair" == *: ]]; then
    while read -r stream pid; do
      connected[$stream]="$pid"
    done < <(pw-dump | jq -r '
      ([.[] | select(.type | endswith(":Client")) | {key: (.id | tostring), value: .info.props["pipewire.sec.pid"]}] | from_entries) as $clients |
      .[] | select(.type | endswith(":Node")) | "\(.id) \($clients[.info.props["client.id"] // "" | tostring] // "")"')
    break
  fi
done

above="$(parents "$window")"
for pair in "$@"; do
  pid="${pair#*:}"
  pid="${pid:-${connected[${pair%%:*}]:-}}"
  [[ "$pid" =~ ^[0-9]+$ ]] || continue
  if grep -qx "$window" <<< "$(parents "$pid")" || grep -qx "$pid" <<< "$above"; then
    echo "${pair%%:*}"
  fi
done
