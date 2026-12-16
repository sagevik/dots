#!/usr/bin/env bash

FONT="Hack Bold 20"
PLAY_ICON="󰐊"
PAUSE_ICON="󰏤"
LOOP_ICON=""
LOOPING_STATUS="Loop"
NOTIFY_TIME=3000

STAT=$(playerctl "status")

if [[ "$STAT" == "Playing" || "$STAT" == "Paused" ]]; then
    MEDIA_ACTIVE=true
else
    MEDIA_ACTIVE=false
fi

menu() {
    fuzzel --dmenu --lines 5 "$@"
}

is_looping() {
    local STAT=$(playerctl loop)
    if [ -z "$STAT" ];then
        LOOP_ICON=""
    elif [ "$STAT" = "None" ]; then
        LOOP_ICON=""
        LOOPING_STATUS="Loop OFF"
    elif [ "$STAT" = "Track" ]; then
        LOOP_ICON="󱍷"
        LOOPING_STATUS="Looping Track"
    elif [ "$STAT" = "Playlist" ]; then
        LOOP_ICON="󱍷"
        LOOPING_STATUS="Looping Playlist"
    else
        echo "wtf"
    fi
    echo "lstat: $STAT"
}

is_looping

if [ -z "$STAT" ]; then
    echo "stat empty"
    LOOP_STAT_ICON="$LOOP_ICON"
elif [ "$STAT" = "Playing" ]; then
    PLAYING=$(playerctl metadata --format '{{artist}} - {{title}}')
    PLAY_STAT_ICON="$PLAY_ICON"
    LOOP_STAT_ICON="$LOOP_ICON"
else
    PLAYING=$(playerctl metadata --format '{{artist}} - {{title}}')
    PLAY_STAT_ICON="$PAUSE_ICON"
    LOOP_STAT_ICON="$LOOP_ICON"
fi

if $MEDIA_ACTIVE; then
    PLAYER_OPTIONS=(
        "  Status":"status"
        "  Play":"play"
        "  Pause":"pause"
        "  Stop":"stop"
        "󰙢  Next":"next"
        "󰙤  Back":"back"
        "󰙤  Previous":"previous"
        "$LOOP_STAT_ICON  $LOOPING_STATUS":"loop"
    )
    MENU_COUNT=9
else
    PLAYER_OPTIONS=(
        "  Spotify":"launch_spotify"
        "󰫔  Drift":"launch_drift"
        "󰫔  VLC":"launch_vlc"
    )
    MENU_COUNT=3
fi

# PLAYER_OPTIONS=(
#     "  Status":"status"
#     "  Play":"play"
#     "  Pause":"pause"
#     "  Stop":"stop"
#     "󰙢  Next":"next"
#     "󰙤  Back":"back"
#     "󰙤  Previous":"previous"
#     "$LOOP_STAT_ICON  $LOOPING_STATUS":"loop"
# )

build_menu() {
    if [[ -n "$PLAYING" ]]; then
        printf '%s\n' "$PLAY_STAT_ICON  $PLAYING"
    fi
    for ENTRY in "${PLAYER_OPTIONS[@]}"; do
      printf '%s\n' "${ENTRY%%:*}"
    done
}

status() {
    STAT=$(playerctl "status")
    if [ -z "$STAT" ]; then
      notify-send -t "$NOTIFY_TIME" "No media currently playing"
    else
        if [ -z "$PLAYING" ];then
            notify-send -t "$NOTIFY_TIME" "Currently nothing playing"
        else
            notify-send -t "$NOTIFY_TIME" "Currently $STAT:" "$PLAYING"
        fi
    fi
}

toggle_looping() {
    [ -z "$STAT" ] && exit 0

    local OPTION=$(echo -e "Off\nTrack\nPlaylist" | menu --lines 3 --prompt "Media")
    case $OPTION in
        "Off")
            playerctl loop none
            ;;
        "Track")
            playerctl loop track
            ;;
        "Playlist")
            playerctl loop playlist
            ;;
        *)
            exit 0 ;;
    esac

    # local loop_status=$(playerctl loop)
    # if [ "$loop_status" = "None" ]; then
    #     playerctl loop track
    # elif [ "$loop_status" = "Track" ];then
    #     playerctl loop none
    # else
    #     echo "no players found"
    # fi
    # playerctl loop track
}

player_action() {
    local selected="$1"

    for entry in "${PLAYER_OPTIONS[@]}"; do
        local key="${entry%%:*}"
        local value="${entry#*:}"

        if [[ "$key" == "$selected" ]]; then
            case "$value" in
                status)   status ;;
                play)     playerctl play ;;
                pause)    playerctl pause ;;
                stop)     playerctl stop ;;
                next)     playerctl next ;;
                previous) playerctl previous; playerctl previous ;;
                back) playerctl position 0 ;;
                loop) toggle_looping ;;
                launch_spotify) spotify-launcher 2>&1 & disown ;;
                launch_vlc) vlc & disown ;;
                launch_mpv) mpv & disown ;;
                launch_drift) drift & disown ;;
            esac
            return
        fi
    done
    # if "$PLAY_STAT_ICON  $PLAYING" selected in mango-menu, toggle playing
    playerctl play-pause
}

# if [ "$STAT" = "Playing" ] || [ "$STAT" = "Paused" ]; then
#     MENU_COUNT=9
# else
#     MENU_COUNT=7
# fi

# ACTION=$(build_menu | fzf --reverse --prompt "Media > ")
ACTION=$(build_menu | menu --lines "$MENU_COUNT" --prompt "Media:")

if [ -z "$ACTION" ]; then
    exit 0
else
    player_action "$ACTION"
fi
