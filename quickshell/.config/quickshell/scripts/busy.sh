#!/usr/bin/env bash
# Prints one line for each thing that a shutdown would cut off, or nothing
set -uo pipefail
shopt -s nullglob

if pgrep -x 'pacman|paru|yay|makepkg|flatpak' >/dev/null || pgrep -f '/update-system$' >/dev/null; then
  echo "Packages are being installed or updated"
fi

# Browsers give unfinished downloads these names
downloads="$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads")"
if [[ -n "$(find "$downloads" -maxdepth 2 \( -name '*.part' -o -name '*.crdownload' \) -mmin -2 -print -quit 2>/dev/null)" ]] ||
  pgrep -x 'curl|wget|aria2c|yt-dlp|rsync' >/dev/null; then
  echo "A download is running"
fi

# Files changed in ~/Cloud. rclone goes on with them the next time, but only on this machine
cloud="$HOME/.cache/rclone/vfsMeta"
if [[ -d "$cloud" ]] && grep -rqE '"Dirty": *true' "$cloud" 2>/dev/null; then
  echo "Files are still being uploaded to the cloud"
fi

steam="${XDG_DATA_HOME:-$HOME/.local/share}/Steam/steamapps/libraryfolders.vdf"
if [[ -f "$steam" ]] && pgrep -x steam >/dev/null; then
  while IFS= read -r library; do
    if [[ -n "$(find "$library/steamapps/downloading" -mmin -1 -type f -print -quit 2>/dev/null)" ]]; then
      echo "Steam is downloading"
      break
    fi
  done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"$/\1/p' "$steam")
fi

# T3 Code threads that run on this machine. Threads on linked machines are in the
# databases there. Subagents count as part of the thread that started them.
t3="$HOME/.t3/userdata"
if pid="$(jq -er .pid "$t3/server-runtime.json" 2>/dev/null)" && kill -0 "$pid" 2>/dev/null; then
  if titles="$(sqlite3 -readonly -cmd '.timeout 1000' "$t3/statev2.sqlite" "
      SELECT DISTINCT root.thread_id, replace(root.title, char(10), ' ')
      FROM orchestration_v2_projection_runs run
      JOIN orchestration_v2_projection_threads thread ON thread.thread_id = run.thread_id
      JOIN orchestration_v2_projection_threads root
        ON root.thread_id = coalesce(json_extract(thread.payload_json, '\$.lineage.rootThreadId'), thread.thread_id)
      WHERE run.status IN ('queued', 'preparing', 'starting', 'running', 'waiting')
        AND thread.deleted_at IS NULL" 2>/dev/null)"; then
    count="$(grep -c . <<< "$titles")"
    title="${titles#*|}"
    if [[ $count -eq 1 ]]; then
      [[ ${#title} -le 50 ]] || title="${title:0:49}…"
      echo "T3 Code is working on “$title”"
    elif [[ $count -gt 1 ]]; then
      echo "T3 Code is working on $count threads"
    fi
  else
    echo "T3 Code is open, but its threads could not be checked"
  fi
fi
exit 0
