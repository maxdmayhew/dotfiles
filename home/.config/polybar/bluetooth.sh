#!/usr/bin/env bash
# polybar bluetooth: icon (blue if on, dim if off, + device name if connected).
# "bluetooth.sh toggle" turns the adapter on/off.
powered=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2}')
if [[ ${1:-} == toggle ]]; then
  [[ $powered == yes ]] && bluetoothctl power off >/dev/null || bluetoothctl power on >/dev/null
  exit
fi
if [[ -z $powered ]]; then echo ""; exit; fi          # no adapter: show nothing
if [[ $powered != yes ]]; then echo "%{F#7a7a7a}󰂲%{F-}"; exit; fi
dev=$(bluetoothctl devices Connected 2>/dev/null | head -1 | cut -d' ' -f3-)
[[ -n $dev ]] && echo "%{F#4a86c8}󰂱%{F-} $dev" || echo "%{F#4a86c8}󰂯%{F-}"
