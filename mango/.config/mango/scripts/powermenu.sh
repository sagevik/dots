#!/bin/sh

menu() {
    fuzzel --dmenu --width 11 --lines 5 "$@"
}

run_dmenu() {
  printf "󰌾 Lock\n󱋒 Suspend\n Logout\n Reboot\n󰐥 Shutdown" | sort | menu --prompt "? "
}

chosen="$(run_dmenu)"
case $chosen in
  "󰌾 Lock")
      sleep 1
      loginctl lock-session
      ;;
  "󱋒 Suspend")
      loginctl lock-session &
      sleep 1
      systemctl suspend
      ;;
  " Logout")
      # End the logind session: back to the tty1 login prompt (mmsg quit
      # would leave the logged-in shell on tty1 behind).
      sleep 1
      loginctl terminate-session "${XDG_SESSION_ID:-self}"
      ;;
  " Reboot")
      sleep 1
      systemctl reboot
      ;;
  "󰐥 Shutdown")
      sleep 1
      systemctl poweroff
      ;;
  *)
      exit 0
      ;;
esac

