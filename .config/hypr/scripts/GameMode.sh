#!/usr/bin/env bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# Game Mode. Turning off all animations

notif="$HOME/.config/hypr/assets/images/ja.png"
SCRIPTSDIR="$HOME/.config/hypr/scripts"


# GameMode.sh [on|off|toggle]. The pack's pause flag is the game mode state, not
# animations.enabled: a config reload turns animations back on mid-game, and a toggle
# reading them then switched game mode on when the game ended (couch mode stayed off).
paused="${XDG_RUNTIME_DIR:-/tmp}/desktop-pack-paused"
mode=${1:-toggle}
if [ "$mode" = toggle ]; then
    if [ -e "$paused" ]; then mode=off; else mode=on; fi
fi
if [ "$mode" = on ] ; then
    hyprctl eval '
      hl.config({
        animations = { enabled = false },
        decoration = { shadow = { enabled = false }, blur = { enabled = false }, rounding = 0 },
        general    = { gaps_in = 0, gaps_out = 0, border_size = 1 },
      })
      hl.window_rule({ match = { class = ".*" }, opacity = "1 override 1 override 1 override" })
      -- fullscreen games skip the compositor vsync (like Windows): more fps, less
      -- input lag; the game'"'"'s own VSync setting still applies. Off again with reload.
      hl.config({ general = { allow_tearing = true } })
      hl.window_rule({ match = { class = "(?i)^(steam_app_.*|.*\\.exe|eden)$" }, immediate = true })'
    awww kill 
    "$SCRIPTSDIR/Pack.sh" pause      # theme pack off while gaming
    qs ipc call osd toast game "Game mode" "On" >/dev/null 2>&1 || notify-send -e -u low -i "$notif" " Gamemode:" " enabled"
    sleep 0.1
    exit
else
	awww-daemon --format xrgb && awww img "$HOME/.config/rofi/.current_wallpaper" &
	sleep 0.1
	"$SCRIPTSDIR/Pack.sh" resume
	${SCRIPTSDIR}/WallustSwww.sh
	sleep 0.5
  hyprctl reload
	${SCRIPTSDIR}/Refresh.sh	 
    qs ipc call osd toast game "Game mode" "Off" >/dev/null 2>&1 || notify-send -e -u normal -i "$notif" " Gamemode:" " disabled"
    exit
fi
hyprctl reload
