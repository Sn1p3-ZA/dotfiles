#!/usr/bin/env bash
# Pick an emoji in Wofi and copy it
set -euo pipefail

list="$(dirname "$(readlink -f "$0")")/../assets/emoji.txt"
choice="$(wofi --dmenu -i --prompt "Emoji" < "$list")" || exit 0
[[ -z "$choice" ]] || printf %s "${choice%% *}" | wl-copy
