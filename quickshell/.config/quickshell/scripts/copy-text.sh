#!/usr/bin/env bash
# copy-text.sh [accent]
# Select part of the screen; the text in it goes to the clipboard.
# Reads every language installed as tesseract-data-*.
set -euo pipefail

accent="${1:-ffffff}"

area="$(slurp -d -b 00000066 -c "${accent#\#}ff" -w 2)" || exit 0
sleep 0.1 # lets the selection box disappear

languages="$(tesseract --list-langs | tail -n +2 | grep -vx osd | paste -sd+)"
# Screen text is small for tesseract, so enlarge it
text="$(grim -g "$area" - |
  magick png:- -colorspace Gray -resize 300% png:- |
  tesseract - - -l "$languages" --psm 6 2>/dev/null)" || {
  notify-send -a "Copy text" "Could not read the screen" "Try again"
  exit 1
}
text="$(sed -e 's/[[:space:]]*$//' <<< "${text//$'\f'/}" | sed -e '/./,$!d')"

if [[ -z "$text" ]]; then
  notify-send -a "Copy text" "No text found" "Try a tighter selection"
  exit 0
fi
wl-copy --type text/plain <<< "$text"
# The body may hold markup from the screen
short="$(head -c 200 <<< "$text" | iconv -c -t UTF-8 | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')"
notify-send -a "Copy text" "Text copied" "$short"
