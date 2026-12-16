#!/bin/sh

font="Hack Bold 20"

menu() {
    fuzzel --dmenu --lines 15 "$@"
}

check_external_monitor() {
    external_count=$(
        wlr-randr --json |
        jq '[.[] | select(.enabled==true and (.name | startswith("eDP") | not))] | length'
    )

    if [ "$external_count" -eq 0 ]; then
        notify-send "Display" "No external monitor connected"
        exit 0
    fi

    return 0
}

mirror_screen() {
    wl-mirror eDP-1 &
    sleep 0.2
    mmsg dispatch tagmon,"$1"
    mmsg dispatch tag,9
    # mmsg dispatch comboview,9
    mmsg dispatch togglefullscreen
    mmsg dispatch focusmon,eDP-1
}

select_and_set_output_mode() {
  # get external monitor name (first non-eDP enabled output)
  output=$(
    wlr-randr --json |
    jq -r '.[] | select(.enabled==true and (.name | startswith("eDP") | not)) | .name' |
    head -n1
  )

  # abort if none found
  [ -z "$output" ] && exit 1

  # get available modes and choose via mango-menu
  modes_list=$(
    wlr-randr --json |
    jq -r --arg out "$output" '
      .[] | select(.name==$out) | .modes[] |
      "\(.width)x\(.height)"
    ' |
    sort -t x -k1,1nr -k2,2nr -u
  )

  # prepend CURRENT
  modes_list="CURRENT"$'\n'"$modes_list"

  # show in mango-menu
  mode=$(echo "$modes_list" | menu --lines 10 --prompt "Mode for $output: ")

  [ -z "$mode" ] && exit 0

  # if CURRENT selected → do nothing
  [ "$mode" = "CURRENT" ] && return 0

  # apply if selected
  [ -n "$mode" ] && wlr-randr --output "$output" --mode "$mode"
}

check_external_monitor

if pgrep -f "wl-mirror" >/dev/null; then
    option=$(echo -e "Stop mirroring" | menu --lines 1 --prompt "? ")
    case $option in
      "Stop mirroring")
          pkill wl-mirror
          $HOME/.config/mango/scripts/lid.sh apply
          ;;
      *)
        exit 0
        ;;
    esac
else
  select_and_set_output_mode

  mirror_screen "$output"
fi
