#!/usr/bin/env bash
# Log out / restart / shut down: hyprshutdown closes the apps gracefully,
# exits Hyprland, then reboots or powers off.
#   Power.sh logout | reboot | poweroff | windows
# windows: restart into Windows once (UEFI BootNext; the boot after that is Linux
# again). Needs system/sudoers.d/reboot-windows installed.
# hyprshutdown runs in its own systemd unit: started from inside Hyprland's
# session it got killed together with Hyprland before it could run
# poweroff/reboot, leaving a black screen with a cursor.
case ${1:-} in
  logout)   label='Logging out...';   post= ;;
  reboot)   label='Restarting...';    post='systemctl reboot' ;;
  poweroff) label='Shutting down...'; post='systemctl poweroff' ;;
  windows)  label='Restarting into Windows...'; post='systemctl reboot'
    num=$(efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\*\? Windows Boot Manager.*/\1/p' | head -1)
    if [[ -z $num ]] || ! sudo -n efibootmgr --bootnext "$num" >/dev/null; then
      msg='Install system/sudoers.d/reboot-windows (see the file)'
      [[ -z $num ]] && msg='No Windows Boot Manager entry in the firmware'
      qs ipc call osd toast error "Can't restart into Windows" "$msg" >/dev/null 2>&1 \
        || notify-send "Can't restart into Windows" "$msg"
      exit 1
    fi ;;
  *) echo "usage: $0 logout|reboot|poweroff|windows" >&2; exit 1 ;;
esac
args=(--no-fork -t "$label")
[[ -n $post ]] && args+=(--post-cmd "$post")
# --wait: when it works, hyprshutdown restarts / powers off before this returns;
# when it fails (e.g. right after an NVIDIA driver update, before the restart, its
# graphics can't start: the new driver files don't match the running driver) we
# fall through and act directly, instead of nothing happening at all.
systemd-run --user --quiet --collect --wait --unit="hyprshutdown-$$" \
  -E WAYLAND_DISPLAY -E HYPRLAND_INSTANCE_SIGNATURE -E XDG_RUNTIME_DIR \
  hyprshutdown "${args[@]}" && exit 0
# hyprshutdown failed, or no systemd user session: last resort, act directly
[[ -n $post ]] && exec $post
hyprctl dispatch 'hl.dsp.exit()'
