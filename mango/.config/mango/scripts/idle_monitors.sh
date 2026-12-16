#!/bin/sh
# idle_monitors.sh off|on - DPMS-style, preserves layout
state="${XDG_RUNTIME_DIR:-/tmp}/mango-slept-outputs"
case "$1" in
  off)
    [ -s "$state" ] && exit 0   # already asleep; don't overwrite with empty list
    wlr-randr --json | jq -r '.[] | select(.enabled) | .name' > "$state"
    while read -r o; do mmsg dispatch sleep_monitor,"$o"; done < "$state" ;;
  on)
    [ -f "$state" ] || exit 0
    while read -r o; do mmsg dispatch wakeup_monitor,"$o"; done < "$state"
    rm -f "$state" ;;
esac
