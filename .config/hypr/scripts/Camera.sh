#!/usr/bin/env bash
# Camera.sh on|off|toggle|restore: switch the built-in webcam on or off for every app.
# "Off" unplugs it in software (USB deauthorize): browsers, Discord, Zoom… see no camera at
# all, even apps that open /dev/video directly. "On" plugs it back in, instantly.
#   restore   at login (configs/Startup_Apps.lua): put back the last choice (it survives reboots)
# Needs system/udev/60-camera-switch.rules (lets the wheel group flip the switch).
# The state ("on"/"off") is in ~/.local/state/camera, read by the quick settings Camera tile.
VENDOR=04ca PRODUCT=707f   # HP Wide Vision HD Camera (lsusb)
state="${XDG_STATE_HOME:-$HOME/.local/state}/camera"

toast() { qs ipc call osd toast camera "$1" "$2" >/dev/null 2>&1 || notify-send "$1" "$2"; }

dev=""
for d in /sys/bus/usb/devices/*; do
  [[ $(cat "$d/idVendor" 2>/dev/null) == "$VENDOR" && $(cat "$d/idProduct" 2>/dev/null) == "$PRODUCT" ]] && dev=$d && break
done
if [[ -z $dev ]]; then
  toast "No camera found" "The built-in camera ($VENDOR:$PRODUCT) isn't connected"
  exit 1
fi

current=$([[ $(cat "$dev/authorized") == 1 ]] && echo on || echo off)
case ${1:-toggle} in
  on|off) want=$1 ;;
  toggle) [[ $current == on ]] && want=off || want=on ;;
  restore) want=$(cat "$state" 2>/dev/null || echo on); [[ $want == "$current" ]] && exit 0 ;;
  *) sed -n '2,7p' "$0"; exit 2 ;;
esac

if ! (echo "$([[ $want == on ]] && echo 1 || echo 0)" > "$dev/authorized") 2>/dev/null; then
  toast "Can't switch the camera" "Install the rule once: sudo bash ~/dotfiles/system/finish-setup.sh"
  exit 1
fi
mkdir -p "${state%/*}"
echo "$want" > "$state"
[[ $1 == restore ]] && exit 0
[[ $want == off ]] && toast "Camera off" "No app can use it until you switch it back on" \
                   || toast "Camera on" "Apps can use the camera again"
