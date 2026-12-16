#!/bin/bash

# Screenshot script for capturing selection, screen and window
# screenshots using grim and slurp. border variable is for
# removing the border of the active window in window screenshot.
#
# Usage:
#   snip.sh [annotate-flag]                     interactive menu
#   snip.sh selection [annotate-flag]           full-res selection, no menu
#   snip.sh window [annotate-flag]              full-res focused window, no menu
#   snip.sh screen [active|all] [annotate-flag] full-res screen; asks scope if omitted
#
# Annotate flags (any position; default: ask after capture):
#   -n, --no-annotate   just capture, no question
#   -a, --annotate      open satty directly, no question

border=2
icon="camera-photo-symbolic"

menu() {
    fuzzel --dmenu --width 17 --lines 5 "$@"
}

usage() {
    notify-send -i "$icon" "Screenshot" \
        "Usage: snip.sh [selection|screen [active|all]|window] [-n|--no-annotate|-a|--annotate]"
    exit 2
}

annotate_image() {
    local filename="$1"
    local choice
    case $annotate in
        no)  return 0 ;;
        yes) satty --filename "$filename" --output-filename "$filename"; return 0 ;;
    esac
    choice=$(printf "No\nYes" | menu --lines 2 --prompt "Annotate? ")
    [ -z "$choice" ] && exit 0
    [ "$choice" = "Yes" ] && satty --filename "$filename" --output-filename "$filename"
}

# Split annotate flags from positional args.
annotate=ask
pos=()
for a in "$@"; do
    case $a in
        -n|--no-annotate) annotate=no ;;
        -a|--annotate)    annotate=yes ;;
        -*)               usage ;;
        *)                pos+=("$a") ;;
    esac
done
set -- "${pos[@]}"
[ $# -le 2 ] || usage

active_monitor() {
    mmsg get all-monitors | jq -r '.monitors[] | select(.active == true) | .name'
}

focused_geometry() {
    mmsg get focusing-client 2>/dev/null \
        | jq -r --argjson b "$border" '
            if (.width // 0) > (2 * $b) then
                "\(.x + $b),\(.y + $b) \(.width - 2*$b)x\(.height - 2*$b)"
            else empty end'
}

# grab the focused window now, before any menu can steal focus
win_geometry=$(focused_geometry)

time=$(date +%Y-%m-%d_%H-%M-%S)
file="$HOME/Pictures/screenshots/screenshot_$time.png"

# Direct mode: first arg picks the type (full quality), skipping the type menu.
scope=""
shown_menu=0
case "${1,,}" in
    "")        ;;
    selection) [ $# -eq 1 ] || usage; choice="Selection" ;;
    window)    [ $# -eq 1 ] || usage; choice="Window" ;;
    screen)
        choice="Screen"
        case "${2,,}" in
            "")     ;;
            active) scope="Active" ;;
            all)    scope="All" ;;
            *)      usage ;;
        esac
        ;;
    *) usage ;;
esac

if [ -z "${choice:-}" ]; then
    choice=$(printf "Selection\nScreen\nWindow\nlo-res Selection\nlo-res Screen\nlo-res Window" \
        | menu --lines 6 --prompt "? ")
    [ -z "$choice" ] && exit 0
    shown_menu=1
fi

args=(-l 0)
case $choice in
    *"lo-res"*) args+=(-s 1) ;;
esac

case $choice in
    *Selection)
        geometry=$(slurp) || exit 0
        args+=(-g "$geometry")
        ;;
    *Screen)
        if [ -z "$scope" ]; then
            scope=$(printf "Active\nAll" | menu --width 20 --lines 2 --prompt "Which monitors? ")
            [ -z "$scope" ] && exit 0
            shown_menu=1
        fi
        if [ "$scope" = "Active" ]; then
            name=$(active_monitor)
            [ -z "$name" ] && { notify-send -i "$icon" "Screenshot" "Could not detect active monitor"; exit 1; }
            args+=(-o "$name")
        fi
        # let the menu surface unmap before capturing
        [ "$shown_menu" -eq 1 ] && sleep 0.2
        ;;
    *Window)
        [ -z "$win_geometry" ] && { notify-send -i "$icon" "Screenshot" "No focused window"; exit 1; }
        args+=(-g "$win_geometry")
        ;;
esac

grim "${args[@]}" "$file" || exit 0
annotate_image "$file"

# History gets the file path (previewed from disk by the clipboard script),
# so the image itself never hits cliphist's 5 MB store limit.
printf '%s' "$file" | cliphist store
# Clipboard still holds the actual image for immediate pasting.
# --sensitive makes the cliphist watcher skip it (no duplicate image entry).
wl-copy --sensitive --type image/png < "$file"

notify-send -i "$icon" "Screenshot" "$choice saved to $file"
