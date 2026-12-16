#!/bin/sh

font="Hack Bold 20"

menu() {
    fuzzel --dmenu --lines 15 "$@"
}

  # get external monitor name (first non-eDP enabled output)
external_monitor_name=$(
    wlr-randr --json |
    jq -r '.[] | select(.name | startswith("eDP") | not) | .name' |
    head -n1
)

external_monitor_count=$(
    wlr-randr --json |
    jq '[.[] | select(.name | startswith("eDP") | not)] | length'
)

is_lid_closed() {
    grep -q "closed" /proc/acpi/button/lid/*/state 2>/dev/null
}

build_menu() {
    printf '%s\n' "Auto"
    printf '%s\n' "EXT"
    if ! is_lid_closed; then
        printf '%s\n' "eDP-1"
    fi
    printf '%s\n' "Manual"
    printf '%s\n' "Mirror"
}

enable_disable_external_monitor() {
    local option=$(printf "on\noff" | menu --lines 2 --prompt "$external_monitor_name")
    case $option in
        "on")
            wlr-randr --output "$external_monitor_name" --on
            ;;
        "off")
            wlr-randr --output "$external_monitor_name" --off
            exit 0
            ;;
        *)
            exit 0
    esac
}

check_external_monitor() {
    if [ "$external_monitor_count" -eq 0 ]; then
        notify-send "Display" "No external monitor connected"
        exit 0
    fi

    return 0
}

select_and_set_output_mode() {
  # abort if none found
  [ -z "$external_monitor_name" ] && exit 1

  # get available modes and choose via mango-menu
  local mode=$(
    wlr-randr --json |
    jq -r --arg out "$external_monitor_name" '
      .[] | select(.name==$out) | .modes[] |
      "\(.width)x\(.height)"
    ' |
    sort -t x -k1,1nr -k2,2nr -u |
    menu --lines 10 --prompt "Mode for $external_monitor_name: "
  )

  # apply if selected
  [ -n "$mode" ] && wlr-randr --output "$external_monitor_name" --mode "$mode"
}

setup_external_display() {
    check_external_monitor
    if ! is_lid_closed; then
        enable_disable_external_monitor
    fi
    select_and_set_output_mode
}



setup_laptop_display() {
    local option=$(printf "on\noff" | menu --lines 2 --prompt "eDP-1")
    case $option in
        "on")
            $HOME/.config/mango/scripts/lid.sh apply
            ;;
        "off")
            check_external_monitor
            kanshictl switch "$(hostnamectl --static)-clamshell"
            ;;
    esac
    exit 0
}

display_option=$(build_menu | menu --lines $(build_menu | wc -l) --prompt "Display Setup: ")

case $display_option in
    "Auto")
        $HOME/.config/mango/scripts/lid.sh apply
        ;;
    "EXT")
        setup_external_display
        ;;
    "eDP-1")
        setup_laptop_display
        ;;
    "Manual")
        wdisplays
        ;;
    "Mirror")
        $HOME/.config/mango/scripts/mirror_screen.sh
        ;;
    *)
        exit
        ;;
esac

