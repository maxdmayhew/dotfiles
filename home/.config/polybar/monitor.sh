#!/usr/bin/env bash
# Open a system monitor in a terminal (right-clicking CPU or memory in polybar).
command -v btop >/dev/null && exec alacritty --title "System monitor" -e btop
exec alacritty --title "System monitor" -e htop
