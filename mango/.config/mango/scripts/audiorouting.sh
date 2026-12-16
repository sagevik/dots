#!/bin/sh

tab="$1"
pavucontrol --tab="$tab" &
mmsg dispatch setkeymode,default

# font="Hack Bold 20"
#
# # Pass variables to wmenu
# run_dmenu() {
#   printf "1 Playback\n2 Recording\n3 Output Devices\n4 Input Devices\n5 Configuration" | sort | wmenu -f "$font" -i -c -l 5 -p "?"
# }
#
# chosen="$(run_dmenu)"
# case $chosen in
#   "1 Playback")
#       pavucontrol --tab=1
#       ;;
#   "2 Recording")
#       pavucontrol --tab=2
#       ;;
#   "3 Output Devices")
#       pavucontrol --tab=3
#       ;;
#   "4 Input Devices")
#       pavucontrol --tab=4
#       ;;
#   "5 Configuration")
#       pavucontrol --tab=5
#       ;;
#   *)
#       exit 0
#       ;;
# esac
#
