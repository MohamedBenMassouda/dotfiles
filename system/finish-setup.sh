#!/usr/bin/env bash
# One-time system steps that need root. Safe to run again: each step checks first.
#   sudo bash ~/dotfiles/system/finish-setup.sh
#
# 1. Game mode's CPU cap rule (tmpfiles.d/cpu-game-cap.conf, used by hypr/scripts/Pack.sh).
# 2. Package cache: keep only the previous version of each package.
# 3. Remove waybar, unused since the bar moved to Quickshell.
# 4. Show what holds the kernel's unreclaimable memory (for checking, changes nothing).
# 5. Weekly disk health check (disk-health/), shown at login by hypr/scripts/DiskHealth.sh.
# 6. Firmware: install fwupd and list available updates (installs nothing by itself).
# 7. systemd-oomd (oomd/): when RAM runs out, close the app using the most memory instead
#    of the whole desktop freezing; hypr/scripts/OomWatch.sh says which app it closed.
# 8. Camera switch rule (udev/60-camera-switch.rules) for hypr/scripts/Camera.sh.
# 9. Compressed swap (zram) at half the RAM instead of 4 GB (zram-generator.conf).
# 10. An 8 GB swap file on the system SSD, used only after zram is full (lower priority):
#     AI model weights barely compress, so when Forge or a training run outgrows RAM they
#     spill here (slower) instead of the job being killed. It lives in its own btrfs
#     subvolume @swap at /swap, so Timeshift snapshots never include it.
# 11. Gaming and upkeep: kernel/memory settings (sysctl.d/), the sched_ext gaming scheduler
#     (scx_lavd: steadier frame times), you in the gamemode group (CPU boost while playing),
#     earlyoom, weekly SSD trim, weekly mirror refresh (reflector/), Bluetooth without
#     Fast Pair (bluetooth/).
# 12. NVIDIA (only with an NVIDIA card): suspend/resume services (without them Hyprland
#     crashes on resume) and the driver options CachyOS ships (modprobe.d/nvidia-perf.conf).
# 13. Bluetooth USB chip kept powered (udev/50-bluetooth-no-autosuspend.rules): headset
#     mic calls go silent otherwise. Matches only the Realtek RTL8822CU.
# 14. 127.0.1.1 <hostname> in /etc/hosts: without it Proton waits ~20 s per game launch.
# 15. Dual boot (only when Windows is in the boot menu): lets hypr/scripts/Power.sh
#     restart into Windows without a password (sudoers.d/reboot-windows).
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo bash $0"; exit 1; }
here=$(dirname "$(readlink -f "$0")")

step() { printf '\n== %s\n' "$*"; }

step "1. Game mode CPU cap"
cp "$here/tmpfiles.d/cpu-game-cap.conf" /etc/tmpfiles.d/
systemd-tmpfiles --create /etc/tmpfiles.d/cpu-game-cap.conf

step "2. Package cache"
pacman -S --needed --noconfirm pacman-contrib
paccache -rk1
paccache -ruk0

step "3. waybar"
pacman -Q waybar &>/dev/null && pacman -Rns --noconfirm waybar || echo "already removed"

step "4. Kernel memory (top 12, for checking)"
slabtop -o -s c | head -19 || true

step "5. Disk health"
pacman -S --needed --noconfirm smartmontools jq
install -m 755 "$here/disk-health/disk-health.sh" /usr/local/bin/disk-health
install -m 644 "$here/disk-health/disk-health.service" "$here/disk-health/disk-health.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now disk-health.timer
systemctl start disk-health.service
cat /var/lib/disk-health/status

step "6. Firmware updates available"
pacman -S --needed --noconfirm fwupd
fwupdmgr refresh --force >/dev/null 2>&1 || true
fwupdmgr get-updates || true
echo "To install them: fwupdmgr update   (laptop on the charger; a BIOS update restarts the laptop)"

step "7. Out-of-memory protection"
install -D -m 644 "$here/oomd/user-service-oomd.conf" /etc/systemd/system/user@.service.d/10-oomd.conf
# no swap-based trigger: it ignores the user units' ManagedOOMPreference, so it killed the
# whole Hyprland session once; memory pressure alone catches the same situations
rm -f /etc/systemd/system/-.slice.d/10-oomd.conf
install -D -m 644 "$here/oomd/oomd.conf" /etc/systemd/oomd.conf.d/10-desktop.conf
systemctl daemon-reload
systemctl enable --now systemd-oomd.service
oomctl | head -20

step "8. Camera switch"
install -m 644 "$here/udev/60-camera-switch.rules" /etc/udev/rules.d/
udevadm control --reload
udevadm trigger --action=add --subsystem-match=usb --attr-match=idVendor=04ca --attr-match=idProduct=707f
udevadm settle
ls -l /sys/bus/usb/devices/*/authorized 2>/dev/null | grep wheel || echo "(camera not found)"

step "9. Compressed swap (zram)"
install -m 644 "$here/zram-generator.conf" /etc/systemd/zram-generator.conf
systemctl daemon-reload
# re-creates the swap at the new size (what's swapped out now moves back into RAM first)
systemctl restart systemd-zram-setup@zram0.service
swapon --show

step "10. Swap file after zram"
if ! swapon --show=NAME --noheadings | grep -qx /swap/swapfile; then
  root_dev=$(findmnt -no SOURCE / | sed 's/\[.*//')
  root_uuid=$(findmnt -no UUID /)
  if ! mountpoint -q /swap; then
    top=$(mktemp -d)
    mount -o subvolid=5 "$root_dev" "$top"        # the btrfs top level, where @, @home… live
    [[ -d $top/@swap ]] || btrfs subvolume create "$top/@swap"
    umount "$top"
    rmdir "$top"
    mkdir -p /swap
    if ! grep -q '[[:space:]]/swap[[:space:]]' /etc/fstab; then
      cp /etc/fstab /etc/fstab.before-swap
      printf 'UUID=%s\t/swap\tbtrfs\tsubvol=/@swap,noatime\t0 0\n' "$root_uuid" >> /etc/fstab
    fi
    systemctl daemon-reload
    mount /swap
  fi
  [[ -f /swap/swapfile ]] || btrfs filesystem mkswapfile --size 8g --uuid clear /swap/swapfile
  grep -q '^/swap/swapfile' /etc/fstab || printf '/swap/swapfile\tnone\tswap\tdefaults,pri=10\t0 0\n' >> /etc/fstab
  swapon -p 10 /swap/swapfile
fi
swapon --show

step "11. Gaming and upkeep"
pacman -S --needed --noconfirm scx-scheds earlyoom reflector gamemode
install -m 644 "$here"/sysctl.d/*.conf /etc/sysctl.d/
sysctl -q --system
sed -i 's/^SCX_SCHEDULER=.*/SCX_SCHEDULER=scx_lavd/' /etc/default/scx
systemctl enable --now scx.service
usermod -aG gamemode "${SUDO_USER:-$(logname)}"     # takes effect at the next login
install -m 644 "$here/reflector/reflector.conf" /etc/xdg/reflector/reflector.conf
install -D -m 644 "$here/bluetooth/no-fastpair.conf" /etc/systemd/system/bluetooth.service.d/no-fastpair.conf
systemctl daemon-reload                             # Bluetooth picks it up at the next boot
systemctl enable --now fstrim.timer reflector.timer earlyoom.service

step "12. NVIDIA"
if grep -qs 0x10de /sys/bus/pci/devices/*/vendor; then
  systemctl enable nvidia-suspend.service nvidia-resume.service nvidia-hibernate.service
  if ! cmp -s "$here/modprobe.d/nvidia-perf.conf" /etc/modprobe.d/nvidia-perf.conf; then
    install -m 644 "$here/modprobe.d/nvidia-perf.conf" /etc/modprobe.d/
    mkinitcpio -P                                   # the driver loads from the initramfs
    echo "NVIDIA options take effect after a restart."
  fi
else
  echo "no NVIDIA card, skipped"
fi

step "13. Bluetooth chip power"
install -m 644 "$here/udev/50-bluetooth-no-autosuspend.rules" /etc/udev/rules.d/
udevadm control --reload

step "14. Hostname in /etc/hosts"
host=$(cat /etc/hostname)
grep -qE "^127\.0\.1\.1[[:space:]]+$host\b" /etc/hosts || printf '127.0.1.1\t%s\n' "$host" >> /etc/hosts
grep '^127' /etc/hosts

step "15. Restart into Windows"
pacman -S --needed --noconfirm efibootmgr
if efibootmgr | grep -q 'Windows Boot Manager'; then
  visudo -cf "$here/sudoers.d/reboot-windows"
  install -m 440 "$here/sudoers.d/reboot-windows" /etc/sudoers.d/
else
  echo "no Windows in the boot menu, skipped"
fi

echo
echo "Done. (System snapshots are Timeshift's: timeshift-autosnap before every update, listed in GRUB.)"
