import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs

// The pack's runner (Flash: pixel Barry, pack.json "desktopRunner" + "hanger")
// lives on empty workspaces. He stands on the bottom edge of the screen; now and
// then he does laps around the whole screen at full speed: up the right wall,
// upside down under the bar, down the left wall, with afterimages and a
// lightning streak behind him, and skids to a stop. Hover him and he's gone
// before you get there: he dashes to another spot and says a line.
// Sits under all windows; only the figure takes the mouse. While he stands still
// nothing redraws; the window only repaints during a dash (a second or two).
PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData.name)
    readonly property bool empty: (monitor?.activeWorkspace?.toplevels?.values.length ?? 1) === 0

    visible: empty && Pack.flag("desktopRunner")
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal        // top edge = under the bar
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    // not "quickshell…": the bar's blur rule matches that (see DesktopMascot.qml)
    WlrLayershell.namespace: "desktop-runner"
    mask: Region { item: runner }

    readonly property int px: 3                // screen pixels per art pixel
    readonly property real fw: 11 * px         // figure size (Runner.qml is 11 x 15)
    readonly property real fh: 15 * px
    readonly property real speed: 5200         // px per second on a lap
    readonly property real gap: 4              // from the screen edge

    // the path around the screen, counted in px from the bottom-left corner:
    // floor (left to right), right wall (up), ceiling under the bar (right to
    // left), left wall (down)
    readonly property real lw: width - fw - 2 * gap      // run length of floor / ceiling
    readonly property real lh: height - fw - 2 * gap     // of the walls
    readonly property real perimeter: 2 * (lw + lh)

    // where he is along the path, and which way he's running (1 = the order above)
    property real s: 0
    property int runDir: 1
    property bool running: false
    property bool skidding: false

    // centre point and rotation (feet towards the nearest edge) for a spot on the path
    function at(p) {
        p = ((p % perimeter) + perimeter) % perimeter;
        const half = fw / 2, edge = gap + fh / 2;
        if (p < lw) return { x: gap + half + p, y: height - edge, rot: 0 };
        p -= lw;
        if (p < lh) return { x: width - edge, y: height - gap - half - p, rot: -90 };
        p -= lh;
        if (p < lw) return { x: width - gap - half - p, y: edge, rot: 180 };
        p -= lw;
        return { x: edge, y: gap + half + p, rot: 90 };
    }
    readonly property var here: at(s)

    function rand(a, b) { return a + Math.random() * (b - a); }

    // a spot on the floor to stop at, as a distance along the path
    function floorSpot() { return rand(0.1, 0.9) * lw; }

    // run `dist` px along the path (negative = backwards), then skid
    function dash(dist) {
        if (dist === 0 || perimeter <= 0) return;
        runDir = dist > 0 ? 1 : -1;
        run.from = s;
        run.to = s + dist;
        run.duration = Math.max(260, Math.abs(dist) / speed * 1000);
        running = true;
        run.restart();
    }
    // whole laps, ending on the floor
    function laps(n) {
        const cur = ((s % perimeter) + perimeter) % perimeter;
        const dir = Math.random() < 0.7 ? 1 : -1;
        let end = floorSpot() - cur;
        end = dir > 0 ? (end < 0 ? end + perimeter : end) : (end > 0 ? end - perimeter : end);
        dash(end + dir * n * perimeter);
    }

    NumberAnimation {
        id: run
        target: win
        property: "s"
        easing.type: Easing.InOutQuad          // floors it, then brakes
        onFinished: {
            win.s = ((win.s % win.perimeter) + win.perimeter) % win.perimeter;
            win.running = false;
            win.skidding = true;
            skid.restart();
        }
    }
    Timer {
        id: skid
        interval: 450
        onTriggered: {
            win.skidding = false;
            idle.interval = win.rand(7000, 18000);
            idle.restart();
        }
    }

    // on his own: mostly a lap or two, sometimes a short dash along the floor
    Timer {
        id: idle
        interval: 3000
        running: win.visible
        onTriggered: {
            if (win.running) return;
            win.bubbleShown = false;
            if (Math.random() < 0.65) win.laps(Math.random() < 0.6 ? 1 : 2);
            else win.dash(win.floorSpot() - win.s);
        }
    }
    onVisibleChanged: if (visible && !running) { s = floorSpot(); idle.restart(); }

    // ---- speech bubble when you try to hover him (shown where he stops) ----
    property bool bubbleShown: false
    property string bubbleQuip: ""
    Timer {
        id: bubbleHold
        interval: 3500
        onTriggered: win.bubbleShown = false
    }
    SpeechBubble {
        target: runner
        quip: win.bubbleQuip
        visible: win.bubbleShown && !win.running
    }

    // ---- afterimages: copies of him a little behind, fading out ----
    Repeater {
        model: 4
        delegate: Loader {
            id: ghost
            required property int index
            readonly property var p: win.at(win.s - win.runDir * (index + 1) * 26)
            x: p.x - width / 2
            y: p.y - height / 2
            width: win.fw
            height: win.fh
            rotation: p.rot
            opacity: 0.45 - index * 0.1
            visible: win.running
            source: win.visible ? Pack.url(Pack.info?.hanger ?? "") : ""
            onLoaded: { item.pose = "swing"; }
            Binding { target: ghost.item; property: "dir"; value: win.runDir; when: ghost.item !== null }
        }
    }

    Item {
        id: runner
        x: win.here.x - width / 2
        y: win.here.y - height / 2
        width: win.fw
        height: win.fh
        rotation: win.here.rot

        // lightning streak behind his back, at waist height
        Canvas {
            width: 70
            height: 10
            x: win.runDir > 0 ? -width + 6 : parent.width - 6
            y: parent.height * 0.45
            visible: win.running
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = body.item ? body.item.trailColor : Theme.accent;
                ctx.lineWidth = 2;
                ctx.lineJoin = "round";
                ctx.beginPath();
                ctx.moveTo(0, 5);
                for (let x = 6, i = 0; x <= width; x += 7, i++) ctx.lineTo(x, i % 2 ? 1 : 9);
                ctx.stroke();
            }
            Component.onCompleted: requestPaint()
        }

        HoverHandler {
            onHoveredChanged: {
                if (!hovered || win.running) return;
                win.bubbleQuip = Pack.quip("hover");
                win.bubbleShown = true;
                bubbleHold.restart();
                // gone before you get there: a dash a third of the way around or more
                win.dash((Math.random() < 0.5 ? 1 : -1) * win.rand(0.3, 0.6) * win.perimeter);
            }
        }

        Loader {
            id: body
            anchors.fill: parent
            source: win.visible ? Pack.url(Pack.info?.hanger ?? "") : ""
            Binding {
                target: body.item
                property: "pose"
                value: win.running ? "swing" : win.skidding ? "land" : "hang"
                when: body.item !== null
            }
            Binding { target: body.item; property: "dir"; value: win.runDir; when: body.item !== null }
        }
    }
}
