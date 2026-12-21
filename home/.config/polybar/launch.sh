#!/usr/bin/env bash
# (Re)start polybar on every connected monitor. Run by i3 (exec_always), so an
# i3 reload/restart picks up config changes.
pkill -x polybar
while pgrep -x polybar >/dev/null; do sleep 0.1; done
if command -v xrandr >/dev/null; then
  for m in $(xrandr --query | awk '/ connected/ {print $1}'); do
    MONITOR=$m polybar --reload main >/dev/null 2>&1 &
  done
else
  polybar --reload main >/dev/null 2>&1 &
fi
