#!/usr/bin/env bash
# wallpaper.sh daily bing|nasa FOLDER   fetches the picture of the day; prints its path and title
# wallpaper.sh split PICTURES FOLDER    links the brighter half in FOLDER/day, the rest in FOLDER/night
set -euo pipefail

get() { curl -sfL --max-time 60 --max-filesize 80M --proto =https --proto-redir =https -A Mozilla/5.0 "$@"; }

daily() {
  local source="$1" folder="$2" id title file
  mkdir -p "$folder"
  new="$(mktemp "$folder/.new-XXXXXX")"
  trap 'rm -f -- "$new" "$new.jpg"' EXIT

  if [[ "$source" == bing ]]; then
    local answer
    answer="$(get "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1")"
    id="$(jq -r '.images[0].startdate' <<< "$answer")"
    title="$(jq -r '.images[0].copyright' <<< "$answer")"
    [[ "$id" =~ ^[0-9]{8}$ ]]
    file="$folder/bing-$id.jpg"
    [[ -s "$file" ]] || get -o "$new" "https://www.bing.com$(jq -r '.images[0].urlbase' <<< "$answer")_UHD.jpg"
  else
    # The newest one that is wide and large enough
    file=""
    while IFS=$'\t' read -r id url title; do
      [[ "$url" == https://www.nasa.gov/* ]] || continue
      [[ ! -s "$folder/nasa-$id.jpg" ]] || { file="$folder/nasa-$id.jpg"; break; }
      [[ ! -e "$folder/.skip-$id" ]] || continue
      get -o "$new" "$url" || continue
      if magick identify -format '%w %h' "$new[0]" | awk '{ exit !($1 >= 1920 && $1 >= $2 * 1.2) }'; then
        file="$folder/nasa-$id.jpg"
        break
      fi
      touch "$folder/.skip-$id"
      : > "$new"
    done < <(get https://www.nasa.gov/feeds/iotd-feed | python3 -c '
import re, sys
import xml.etree.ElementTree as ET
for item in ET.fromstring(sys.stdin.buffer.read()).iter("item"):
    link, picture = item.findtext("link") or "", item.find("enclosure")
    name = re.sub(r"[^a-z0-9-]", "", link.rstrip("/").split("/")[-1].lower())[:80]
    if name and picture is not None:
        print(name, picture.get("url", ""), " ".join((item.findtext("title") or "").split()), sep="\t")
')
    [[ -n "$file" ]] || exit 1
  fi

  if [[ ! -s "$file" ]]; then
    # Written again, so that nothing but a picture is kept, and no larger than 4K needs
    magick "$new[0]" -auto-orient -resize '3840x3840>' -strip -quality 92 "jpg:$new.jpg"
    mv -- "$new.jpg" "$file"
  fi
  touch -- "$file"
  # Two weeks of them
  find "$folder" -maxdepth 1 -type f \( -name 'bing-*.jpg' -o -name 'nasa-*.jpg' \) -printf '%T@ %p\0' |
    sort -zrn | tail -zn +15 | cut -zd' ' -f2- | xargs -0r rm -f --
  printf '%s\t%s\n' "$file" "$title"
}

split() {
  local pictures="$1" folder="$2" sorted half
  mapfile -d '' -t sorted < <(
    find -L "$pictures" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 |
      xargs -0rP 4 -n 1 sh -c 'light="$(magick -define jpeg:size=128x128 "$1[0]" -resize 64x64! -colorspace Gray -format "%[fx:mean]" info: 2>/dev/null)" && printf "%s %s\0" "$light" "$1"' _ |
      LC_ALL=C sort -zg | cut -zd' ' -f2-
  )
  mkdir -p "$folder/day" "$folder/night"
  find "$folder/day" "$folder/night" -maxdepth 1 -type l -delete
  [[ ${#sorted[@]} -gt 0 ]] || exit 1
  half=$((${#sorted[@]} / 2))
  ln -s -t "$folder/night" -- "${sorted[@]:0:$((half > 0 ? half : 1))}"
  ln -s -t "$folder/day" -- "${sorted[@]:$half}"
  echo "$folder"
}

case "${1:-}" in
  daily)
    # Without a connection the last picture stays
    if ! "$0" fetch "$2" "$3"; then
      last="$(find "$3" -maxdepth 1 -type f -name "$2-*.jpg" -printf '%T@ %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)"
      [[ -z "$last" ]] || printf '%s\t\n' "$last"
      exit 1
    fi
    ;;
  fetch) daily "$2" "$3" ;;
  split) split "$2" "$3" ;;
  *) echo "Usage: wallpaper.sh daily bing|nasa FOLDER | split PICTURES FOLDER" >&2; exit 2 ;;
esac
