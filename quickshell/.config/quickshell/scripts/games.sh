#!/usr/bin/env bash
# Prints the address of every open game window.
# Steam gives the games it starts their app number in the environment.
set -uo pipefail

hyprctl clients -j | jq -r '.[] | "\(.address) \(.pid) \(.contentType) \(.class)"' |
  while read -r address pid content class; do
    case "$class" in
      steam | steamwebhelper) continue ;;
      steam_app_* | gamescope) echo "$address"; continue ;;
    esac
    if [[ "$content" == game ]] || grep -qsz '^SteamAppId=[1-9]' "/proc/$pid/environ"; then
      echo "$address"
    fi
  done
