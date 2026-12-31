#!/usr/bin/env bash
# sound-preset.sh bass|voice
# Puts an equaliser between the apps and the sound output until it is stopped. It is a
# WirePlumber "smart filter", so the chosen output and its volume stay as they are.
set -euo pipefail

# Lines of: filter, frequency, Q, gain. The first lowers everything, so that a boost
# cannot make loud sound crackle.
case "${1:-}" in
  bass) bands=("bq_highshelf 0 1.0 -6" "bq_lowshelf 110 0.7 6" "bq_peaking 60 1.0 2" "bq_peaking 300 1.0 -1.5") ;;
  voice) bands=("bq_highshelf 0 1.0 -4" "bq_lowshelf 180 0.7 -6" "bq_peaking 2500 0.8 4" "bq_highshelf 9000 0.7 -2") ;;
  *) echo "Usage: sound-preset.sh bass|voice" >&2; exit 2 ;;
esac

config="$XDG_RUNTIME_DIR/desktop-sound-preset.conf"
nodes="" links="" i=0
for band in "${bands[@]}"; do
  read -r label freq q gain <<< "$band"
  i=$((i + 1))
  nodes+="{ type = builtin name = b$i label = $label control = { \"Freq\" = $freq \"Q\" = $q \"Gain\" = $gain } } "
  [[ $i -eq 1 ]] || links+="{ output = \"b$((i - 1)):Out\" input = \"b$i:In\" } "
done

cat > "$config" <<CONF
context.properties = { log.level = 0 }
context.spa-libs = {
  audio.convert.* = audioconvert/libspa-audioconvert
  support.* = support/libspa-support
}
context.modules = [
  { name = libpipewire-module-rt args = { } flags = [ ifexists nofail ] }
  { name = libpipewire-module-protocol-native }
  { name = libpipewire-module-client-node }
  { name = libpipewire-module-adapter }
  { name = libpipewire-module-filter-chain
    args = {
      node.description = "Sound preset"
      media.name = "Sound preset"
      filter.graph = { nodes = [ $nodes ] links = [ $links ] }
      audio.channels = 2
      audio.position = [ FL FR ]
      capture.props = {
        node.name = "desktop_sound_preset"
        media.class = Audio/Sink
        filter.smart = true
        filter.smart.name = "desktop-sound-preset"
      }
      playback.props = {
        node.name = "desktop_sound_preset_out"
        node.passive = true
        stream.dont-remix = true
      }
    }
  }
]
CONF

# One left behind by a shell that crashed would work twice
pkill -f "^pipewire -c $config\$" || true
# Ends together with the shell
exec setpriv --pdeathsig TERM pipewire -c "$config"
