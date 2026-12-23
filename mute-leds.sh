#!/usr/bin/env bash
# Light the mute / mic-mute key LEDs from the mute state of whatever the default
# output and input are (PipeWire), not just the laptop's own sound card.
# Needs: pactl (pulseaudio), wpctl (wireplumber), grep; and write access to
# /sys/class/leds/hda::{mute,micmute}/brightness (see module.nix's udev rule).
set -euo pipefail

led() { # led name, wpctl target
  local v=0 f="/sys/class/leds/$1/brightness"
  if wpctl get-volume "$2" 2>/dev/null | grep -q MUTED; then v=1; fi
  if [ -w "$f" ]; then echo "$v" >"$f"; fi
}

update() {
  led hda::mute @DEFAULT_AUDIO_SINK@
  led hda::micmute @DEFAULT_AUDIO_SOURCE@
}

update
pactl subscribe | while read -r line; do
  case "$line" in
    *" on sink "* | *" on source "* | *" on server "*) update ;;
  esac
done
