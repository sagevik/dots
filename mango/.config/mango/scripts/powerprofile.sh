#!/usr/bin/env bash

font="Hack Bold 20"

notify() {
    notify-send "Power Profile" "Set to $1"
}

update_bar() {
    sleep 2
    qs -c bar ipc call powerprofile refresh
}

declare -A profiles=(
  [" Balanced"]="balanced"
  ["󰪥 Performance"]="performance"
  ["󰄰 Power saver"]="power-saver"
)

get_current_profile_key() {
  local current_value
  current_value=$(tlpctl get)
  for key in "${!profiles[@]}"; do
    if [ "${profiles[$key]}" = "$current_value" ]; then
      echo "$key"
      return
    fi
  done
  echo "Unknown"
}

build_menu() {
  local current
  current=$(tlpctl get)

  for key in "${!profiles[@]}"; do
    if [ "${profiles[$key]}" = "$current" ]; then
      printf '* %s\n' "$key"
    else
      printf '%s\n' "$key"
    fi
  done
}

run_menu() {
  local current_profile
  current_profile=$(get_current_profile_key)
  build_menu | sort | fuzzel --dmenu --lines 3 --width 16 --font "Hack:style=Bold:size=20" --prompt "Profile "
}


if [ "$1" = "set" ]; then

  if [ ! -z "$2" ]; then
    tlpctl set "$2"
    update_bar
    exit 0
  fi

  chosen=$(run_menu)
  [ -z "$chosen" ] && exit 0

  if [[ -n "${profiles[$chosen]}" ]]; then
      tlpctl set "${profiles[$chosen]}"
      # notify "${profiles[$chosen]}"
      update_bar
  fi

  exit 0
fi

