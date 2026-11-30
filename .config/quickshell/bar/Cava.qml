import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import qs

// Audio visualiser (cava). Only runs while something is playing, so it costs
// nothing when idle (the bars stay, flat), and stops while this screen shows a
// fullscreen window (a game or video): its redraws (cava.conf framerate) kept the compositor busy behind it.
Label {
    id: root

    readonly property string blocks: "▁▂▃▄▅▆▇█"
    property ShellScreen screen
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool fullscreenHere: Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false

    readonly property string flat: "▁".repeat(12)

    text: flat
    onPlayingChanged: if (!playing) text = flat
    color: Theme.accent
    font.family: Theme.font

    Process {
        running: root.playing && !root.fullscreenHere
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]

        stdout: SplitParser {
            onRead: data => root.text = data.split(";").filter(v => v !== "").map(v => root.blocks[Number(v)] ?? "▁").join("")
        }
    }
}
