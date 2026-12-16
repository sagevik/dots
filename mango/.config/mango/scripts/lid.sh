#!/bin/sh
# lid.sh fold|unfold|apply|reload|hook|modes
#   fold/unfold : mango switchbinds (lid state passed explicitly)
#   apply       : choose profile from current lid + output state (F11, displays.sh)
#   reload      : mango exec= on every config reload (mango re-enables all outputs)
#   hook        : kanshi exec for laptop/docked profiles: upgrade modes, then lid check
#   modes       : kanshi exec for clamshell profiles: upgrade modes only (no switching)
host=$(hostnamectl --static)

lid_closed() { grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null; }

has_external() {
    wlr-randr --json |
        jq -e 'any(.[]; .name | test("^(eDP|LVDS|DSI)") | not)' >/dev/null
}

# kanshi profiles: <host>[-docked|-clamshell] for machines with their own
# profiles, else the generic laptop[-docked|-clamshell] ones (any eDP panel).
switch_profile() {
    kanshictl switch "$host$1" >/dev/null 2>&1 && return 0
    kanshictl switch "laptop$1" >/dev/null 2>&1 && return 0
    notify-send -u critical "Display" "No matching kanshi profile: $host$1 or laptop$1"
    return 1
}

# Upgrade externals still at their EDID-preferred mode to the largest mode with
# the same aspect ratio (then highest refresh). Explicit kanshi modes are left
# alone (current != preferred), which also makes this idempotent.
upgrade_external_modes() {
    wlr-randr --json | jq -r '
        .[] | select(.enabled)
        | select(.name | test("^(eDP|LVDS|DSI)") | not)
        | select(any(.modes[]; .current and .preferred))
        | .name as $n
        | (.modes[] | select(.preferred)) as $p
        | .modes
        | map(select(.width * $p.height == .height * $p.width))
        | map(select(.refresh < 61))
        | sort_by(-(.width * .height), -.refresh)
        | .[0:4][]
        | "\($n) \(.width)x\(.height)@\(.refresh)Hz \(.preferred)"
    ' | {
        finished=
        while read -r out mode pref; do
            [ "$out" = "$finished" ] && continue
            if [ "$pref" = true ]; then finished=$out; continue; fi   # reached preferred: stop
            wlr-randr --output "$out" --mode "$mode" 2>/dev/null && finished=$out
        done
    }
}

on_closed() {
    if has_external; then
        switch_profile -clamshell
    else
        loginctl lock-session
        sleep 1
        systemctl suspend
    fi
}

# Re-derive the profile from scratch. `kanshictl switch` is a no-op when the
# target is already kanshi's current profile, even if the compositor changed
# the output state behind kanshi's back (mango reload enables every output).
# `kanshictl reload` clears current_profile and re-matches in file order:
# <host>/<host>-docked match first, their exec runs `lid.sh hook`, which
# switches to -clamshell (or suspends) when the lid is closed.
reapply() {
    kanshictl reload >/dev/null 2>&1
}

on_open() {
    if has_external; then
        switch_profile -docked
    else
        switch_profile ""
    fi
}

case "$1" in
    fold)   on_closed ;;
    unfold) on_open ;;
    apply)  reapply ;;
    reload) pgrep -x kanshi >/dev/null && reapply ;;
    hook)   upgrade_external_modes; lid_closed && on_closed ;;
    modes)  upgrade_external_modes ;;
    *)      echo "usage: ${0##*/} fold|unfold|apply|reload|hook|modes" >&2; exit 2 ;;
esac
exit 0
