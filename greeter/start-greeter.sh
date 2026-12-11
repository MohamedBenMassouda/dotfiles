#!/bin/sh
# greetd runs this as the "greeter" user (/etc/greetd/config.toml).
# Starts the graphical login screen (Hyprland + Quickshell). A normal login ends
# it with exit code 0; if it crashes or can't start, show a text login instead
# so you're never stuck at a black screen.

# the greeter account has no home folder: give it a throwaway one for caches/settings
export HOME=/tmp/greeter
export XDG_CACHE_HOME=$HOME/.cache XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_DATA_HOME=$HOME/.local/share
mkdir -p "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_DATA_HOME"

# no audio on the login screen: its PipeWire would take the Bluetooth headset (hands-free)
# profile before your session does ("RFCOMM server failed ... Address already in use")
systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1 || true

rm -f "$HOME/greeter-failed"
# Hyprland crashes after it has already quit, when it frees the NVIDIA
# graphics context on exit (aquamarine, upstream bug). start-hyprland still
# reports a clean exit and your session starts fine, but every login wrote a
# crash dump at the moment your desktop was starting. No dumps for the login screen.
ulimit -c 0
if start-hyprland -- -c /etc/greetd/greeter/hyprland.lua >/tmp/greeter-hyprland.log 2>&1 &&
   [ ! -e "$HOME/greeter-failed" ]; then
  exit 0
fi
# the graphical login screen didn't work: text login (agreety) instead
exec agreety --cmd "uwsm start -e -D Hyprland hyprland.desktop"
