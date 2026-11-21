-- Default startup apps. Add your own in UserConfigs/Startup_Apps.lua
local lib = require("lib")
local s = lib.scriptsDir
local app = lib.app  -- runs via uwsm-app in a uwsm session

-- Video wallpaper chosen in WallpaperSelect.sh? (path stored in this file)
local live = io.open(lib.hypr .. "/wallpaper_effects/.live_wallpaper", "r")
local livewallpaper = live and live:read("l")
if live then live:close() end

hl.on("hyprland.start", function()
    if livewallpaper and livewallpaper ~= "" then
        hl.exec_cmd(app("mpvpaper '*' -o 'load-scripts=no no-audio --loop' '" .. livewallpaper .. "'"))
    else
        hl.exec_cmd(app("awww-daemon --format xrgb"))
    end
    if not lib.uwsm then -- uwsm exports the environment itself
        hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
        hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XCURSOR_THEME XCURSOR_SIZE")
    end
    hl.exec_cmd(s .. "/Dropterminal.sh kitty")
    hl.exec_cmd(s .. "/Polkit.sh")
    hl.exec_cmd(app("kdeconnectd"))  -- phone: notifications, battery, file sharing (quick settings)
    -- bar, flyouts, notifications, panels (~/.config/quickshell). Under uwsm it runs
    -- as a service that restarts itself if it crashes (systemd/user/quickshell.service)
    -- After a Hyprland crash the watchdog restarts it (without uwsm's
    -- environment) while the service copy may still be running: reuse that one
    -- instead of starting a second bar.
    if lib.uwsm then
        hl.exec_cmd("systemctl --user restart quickshell.service")
    else
        hl.exec_cmd("sh -c 'if systemctl --user is-active -q quickshell.service; then systemctl --user restart quickshell.service; else pgrep -x qs >/dev/null || qs; fi'")
    end
    hl.exec_cmd(app("hypridle"))
    -- controller on the desktop (couch mode) + Home button = game launcher; needs python-evdev
    -- it keeps one copy running itself (a lock file): a `pgrep -f` guard here matched its
    -- own `sh -c` line, which names the script, so couch mode never started
    hl.exec_cmd(s .. "/ControllerDesk.py")
    -- switches Bluetooth off and on when the Realtek chip gets stuck, then reconnects (one copy, lock file)
    hl.exec_cmd(s .. "/BtWatch.sh")
    -- Spotifast starts at full volume each launch: remember its volume and put it back
    hl.exec_cmd(s .. "/PlayerVolume.sh")
    -- warns if the weekly disk check (system/disk-health) found a drive reporting trouble
    hl.exec_cmd(s .. "/DiskHealth.sh")
    -- says which app systemd-oomd closed when memory ran out (system/oomd/)
    hl.exec_cmd(s .. "/OomWatch.sh")
    -- pictures shared from the phone (KDE Connect) go straight into the clipboard
    hl.exec_cmd(s .. "/PhoneReceive.sh")
    -- camera stays off after a reboot if it was switched off (quick settings Camera tile)
    hl.exec_cmd(s .. "/Camera.sh restore")
    hl.exec_cmd(s .. "/Hyprsunset.sh init")
    hl.exec_cmd(app("wl-paste --type text --watch cliphist store"))
    hl.exec_cmd(app("wl-paste --type image --watch cliphist store"))
end)
