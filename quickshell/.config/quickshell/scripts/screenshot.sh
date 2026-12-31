#!/usr/bin/env bash
# screenshot.sh region|window|screen [accent]
# Copies the picture, then offers to save or annotate it in a notification.
set -euo pipefail

mode="${1:-region}"
accent="${2:-ffffff}"
look=(-b 00000066 -c "${accent#\#}ff" -w 2)

case "$mode" in
  region) area="$(slurp -d "${look[@]}")" || exit 0 ;;
  window)
    shown="$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')"
    area="$(hyprctl clients -j |
      jq -r --argjson shown "$shown" '.[] | select(.workspace.id as $w | $shown | index($w)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' |
      slurp -r "${look[@]}")" || exit 0
    ;;
  screen) area="" ;;
  *) echo "Use region, window or screen" >&2; exit 1 ;;
esac

folder="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"
name="$(date +%Y-%m-%d_%H-%M-%S).png"
# In memory, and gone at logout unless saved
shot="$(mktemp --tmpdir="${XDG_RUNTIME_DIR:-/tmp}" screenshot-XXXXXX.png)"

if [[ -n "$area" ]]; then
  sleep 0.1 # lets the selection box disappear
  grim -g "$area" "$shot"
else
  grim -o "$(hyprctl monitors -j | jq -r '.[] | select(.focused).name')" "$shot"
fi
wl-copy --type image/png < "$shot"

# Ends when the notification is closed or dismissed
choice="$(notify-send -a Screenshot -i "$shot" -A save="Save" -A edit="Annotate" "Screenshot copied" "Paste it anywhere")" || true
case "$choice" in
  save)
    mkdir -p "$folder"
    mv -- "$shot" "$folder/$name"
    if [[ "$(notify-send -a Screenshot -A open="Show in folder" "Screenshot saved" "$folder/$name")" == open ]]; then
      xdg-open "$folder"
    fi
    ;;
  edit)
    mkdir -p "$folder"
    satty --filename "$shot" --output-filename "$folder/$name" --copy-command wl-copy --early-exit save
    unlink "$shot"
    ;;
  *) unlink "$shot" ;;
esac
