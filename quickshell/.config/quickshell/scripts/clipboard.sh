#!/usr/bin/env bash
# Pick something from the clipboard history in Wofi and copy it again
set -euo pipefail

thumbs="${XDG_RUNTIME_DIR:-/tmp}/clipboard-thumbs"
mkdir -p "$thumbs"
mapfile -t entries < <(cliphist list | head -n 200)

if [[ ${#entries[@]} -eq 0 ]]; then
  notify-send -a Clipboard "Clipboard history is empty"
  exit 0
fi

show() {
  local entry id text
  for entry in "${entries[@]}"; do
    id="${entry%%$'\t'*}"
    text="${entry#*$'\t'}"
    if [[ "$text" =~ ^\[\[\ binary\ data\ .*\ (png|jpeg|jpg)\ ([0-9]+x[0-9]+) ]]; then
      [[ -s "$thumbs/$id" ]] || cliphist decode <<< "$entry" > "$thumbs/$id"
      echo "img:$thumbs/$id:text:Picture, ${BASH_REMATCH[2]}"
    else
      echo "${text//img:/img }"
    fi
  done
  echo "Clear the history"
}

line="$(show | wofi --dmenu -i --allow-images --prompt "Clipboard" -D dmenu-print_line_num=true -D image_size=64)" || exit 0
[[ "$line" =~ ^[0-9]+$ ]] || exit 0

if [[ "$line" -eq ${#entries[@]} ]]; then
  cliphist wipe
  rm -f -- "${thumbs:?}"/*
else
  cliphist decode <<< "${entries[$line]}" | wl-copy
fi
