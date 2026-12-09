-- Your keybinds. Default apps ($term, $files) come from UserConfigs/01-UserDefaults.conf
local lib = require("lib")
local s, us = lib.scriptsDir, lib.UserScripts
local exec = hl.dsp.exec_cmd
local bind, app = lib.bind, lib.app
-- same key again closes it (UserScripts/menu-toggle.sh)
local rofi = "bash -c 'source " .. us .. "/menu-toggle.sh; menu_toggle launcher && rofi -show drun -modi drun,filebrowser,run,window'"

bind("SUPER + Super_L", "App launcher (tap SUPER)", exec(rofi), { release = true })
bind("SUPER + D", "App launcher", exec(rofi))
bind("SUPER + SHIFT + Return", "Dropdown terminal", exec(s .. "/Dropterminal.sh " .. lib.term))
-- -1: new terminals open as windows of the running kitty (one OpenGL context on the NVIDIA
-- card instead of one per process, about 45 MB of video memory each)
bind("SUPER + Return", "Terminal", exec(app(lib.term .. " -1")))
bind("SUPER + E", "File manager", exec(app(lib.files)))
bind("SUPER + SHIFT + O", "Change oh-my-zsh theme", exec(us .. "/ZshChangeTheme.sh"))
bind("SUPER + SHIFT + D", "Color picker", exec(us .. "/ColorPick.sh"))
bind("SUPER + SHIFT + T", "Copy text from screen (OCR)", exec(us .. "/OcrScreen.sh"))
bind("SUPER + CTRL + H", "Open Hyprland wiki", exec("xdg-open https://wiki.hypr.land/"))
bind("SUPER + V", "Clipboard history", exec(s .. "/ClipManager.sh"))
bind("SUPER + SHIFT + V", "Clipboard images", exec(us .. "/ClipImages.sh"))
bind("ALT + Tab", "Next window", hl.dsp.window.cycle_next())
bind("ALT + SHIFT + Tab", "Previous window", hl.dsp.window.cycle_next({ next = false }))
bind("SUPER + L", "Lock screen", exec(s .. "/LockScreen.sh"))
bind("SUPER + J", "Toggle focus-follows-mouse", function()
    local on = hl.get_config("input.follow_mouse") ~= 0
    hl.config({ input = { follow_mouse = on and 0 or 1 } })
    hl.exec_cmd(on and "qs ipc call osd toast mouse-off 'Focus follows mouse: off' 'Click a window to focus it'"
                   or "qs ipc call osd toast mouse 'Focus follows mouse: on' ''")
end)
bind("SUPER + K", "Keybind cheat sheet", exec(s .. "/KeyBinds.sh"))
bind("SUPER + Escape", "Dismiss flyout and pop-ups", exec("qs ipc call osd hide"))
bind("SUPER + ALT + M", "Find the mouse pointer (spider-tracer)", exec("qs ipc call tracer fire"))
bind("SUPER + SHIFT + W", "Random wallpaper", exec(us .. "/WallpaperRandom.sh"))
-- Rofi menus
bind("SUPER + T", "Open project (tmux)", exec(us .. "/ProjectPicker.sh"))
bind("SUPER + X", "Switch to window", exec(us .. "/WindowSwitcher.sh"))
bind("SUPER + ALT + A", "Audio output/input", exec(us .. "/AudioSwitch.sh"))
bind("SUPER + CTRL + G", "Game launcher", exec(us .. "/GameLauncher.py"))
bind("SUPER + A", "Workspace overview", exec("qs ipc call overview toggle"))
bind("SUPER + P", "Media controls", exec(us .. "/MediaMenu.sh"))
bind("SUPER + SHIFT + P", "Screenshot menu", exec(us .. "/ScreenshotMenu.sh"))
bind("SUPER + SHIFT + L", "Brightness menu", exec(us .. "/BrightnessMenu.sh"))
bind("SUPER + CTRL + R", "Recording menu", exec(us .. "/RecordMenu.sh"))
bind("SUPER + ALT + D", "Dev menu (containers, ports, lazygit)", exec(us .. "/DevMenu.sh"))
bind("SUPER + ALT + N", "New note", exec(us .. "/Notes.sh new"))
bind("SUPER + SHIFT + N", "Search notes", exec(us .. "/Notes.sh search"))
bind("SUPER + ALT + V", "Send clipboard to phone", exec(s .. "/PhoneSend.sh"))  -- KDE Connect
bind("SUPER + ALT + G", "Switch primary GPU (next login)", exec(us .. "/GpuPrimary.sh toggle"))
bind("SUPER + ALT + P", "Cycle power profile", exec(us .. "/PowerProfile.sh"))
bind("SUPER + SHIFT + R", "Start/stop screen recording", exec(us .. "/ScreenRecord.sh"))
bind("SUPER + ALT + H", "Connect/disconnect headphones", exec(us .. "/Headphones.sh"))
bind("SUPER + ALT + T", "Bluetooth manager", exec("command -v bluetui >/dev/null && " .. lib.term .. " --class bluetui -e bluetui || blueman-manager"))

-- Media
bind("SUPER + ALT + Right", "Next track", exec(s .. "/MediaCtrl.sh --nxt"))
bind("SUPER + ALT + Left", "Previous track", exec(s .. "/MediaCtrl.sh --prv"))
bind("SUPER + ALT + X", "Stop media", exec(s .. "/MediaCtrl.sh --stop"))
bind("SUPER + ALT + Space", "Play/pause", exec(s .. "/MediaCtrl.sh --pause"))
bind("SUPER + ALT + Up", "Volume up", exec(s .. "/Volume.sh --inc"), { repeating = true })
bind("SUPER + ALT + Down", "Volume down", exec(s .. "/Volume.sh --dec"), { repeating = true })
-- Laptop screen on/off: it is wired to the Intel chip, so every frame it shows is copied over
-- from the NVIDIA card. Off = smoother MSI. On again = reload (re-applies monitors.lua)
bind("SUPER + F7", "Toggle laptop screen", exec([[bash -c 'hyprctl monitors -j | jq -e "any(.name == \"eDP-1\")" >/dev/null && hyprctl eval "hl.monitor({ output = \"eDP-1\", disabled = true })" || hyprctl reload']]))
