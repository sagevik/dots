#!/bin/sh
# fuzzel prompt -> shell OSD via IPC (0-100)
br=$(fuzzel --dmenu --lines 0 --prompt "Set Brightness: " </dev/null) || exit 0
case $br in ''|*[!0-9]*) exit 0 ;; esac
[ "$br" -le 100 ] && qs -c bar ipc call osd brightnessSet "$br"
