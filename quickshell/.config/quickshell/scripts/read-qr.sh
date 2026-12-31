#!/usr/bin/env bash
# read-qr.sh [accent]
# Select a QR code or barcode on the screen; what it says goes to the clipboard, but not
# into the clipboard history, because codes often hold passwords.
set -euo pipefail

accent="${1:-ffffff}"

area="$(slurp -d -b 00000066 -c "${accent#\#}ff" -w 2)" || exit 0
sleep 0.1 # lets the selection box disappear

# Small codes are easier to read enlarged, and a white edge helps with tight selections
picture() { grim -g "$area" - | magick png:- -alpha off "$@" -bordercolor white -border 40 png:-; }
text="$(picture | zbarimg -q --raw --nodbus - 2>/dev/null)" ||
  text="$(picture -resize 300% | zbarimg -q --raw --nodbus - 2>/dev/null)" ||
  text="$(picture -negate | zbarimg -q --raw --nodbus - 2>/dev/null)" || {
  notify-send -a "QR code" "No code found" "Select the whole code, with some space around it"
  exit 0
}

wl-copy --sensitive --type text/plain -- "$text"

if [[ "$text" =~ ^https?://([^/[:space:]?#]+)[^[:space:]]*$ ]]; then
  # The real address, so that a misleading one stands out
  site="$(sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<< "${BASH_REMATCH[1]}")"
  if [[ "$(notify-send -a "QR code" -A open="Open" "Link copied" "$site")" == open ]]; then
    xdg-open "$text"
  fi
elif [[ "$text" == WIFI:* ]]; then
  notify-send -a "QR code" "Wi-Fi details copied" "They are not kept in the clipboard history"
else
  notify-send -a "QR code" "Code copied" "It is not kept in the clipboard history"
fi
