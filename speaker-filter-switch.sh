#!/bin/bash
# Bypass the speaker filter while the 3.5 mm headphone port is active.
export LC_ALL=C
SINK=alsa_output.pci-0000_00_1b.0.analog-stereo
FILTER=effect_input.t440p_speaker
last=
update() {
  local id port off
  id=$(pw-cli info "$FILTER" 2>/dev/null | awk '$1 == "id:" {print $2; exit}')
  [ -n "$id" ] || { last=; return; }
  port=$(pactl list sinks | awk -v s="$SINK" '$1=="Name:"{n=$2} n==s && /Active Port:/{print $3; exit}')
  case $port in *headphones*) off=true ;; *) off=false ;; esac
  [ "$last" = "$id $off" ] && return
  pw-metadata -n filters "$id" filter.smart.disabled "$off" Spa:String:JSON >/dev/null && last="$id $off"
  echo "port=$port filter_disabled=$off"
}
update
while read -r line; do
  case $line in *" on sink #"* | *" on card #"*) update ;; esac
done < <(pactl subscribe)
exit 1  # subscription ended: let systemd restart us
