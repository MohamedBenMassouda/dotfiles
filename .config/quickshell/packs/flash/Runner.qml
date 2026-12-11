import QtQuick
import qs

// Flash pack workspace runner: a pixel-art Barry Allen (11 x 15 pixels, drawn
// for this pack). He stands on the active workspace and runs to the new one,
// leaving a lightning streak. Workspaces.qml treats a figure with `runs: true`
// as a runner (no thread, straight fast moves) and sets:
//   pose  "hang" standing (at rest), "swing" running, "land" skidding to a stop
//   dir   1 running right, -1 running left (he faces that way)
// trailColor: colour of the lightning streak Workspaces.qml draws behind him.
Canvas {
    id: root

    readonly property bool runs: true
    property string pose: "hang"
    property int dir: 1
    readonly property real attachX: 0.5
    readonly property color trailColor: colors.Y

    implicitWidth: 11
    implicitHeight: 15
    antialiasing: false
    onPoseChanged: requestPaint()
    onWidthChanged: requestPaint()

    // R suit, D shading / boots, Y lightning (ear bolts, emblem, streak), W emblem disc,
    // S skin (the mask leaves the lower face bare). Suits (pack.json) override R D Y W.
    readonly property var base: ({ R: "#C8102E", D: "#7A0A1C", Y: "#F2B705", W: "#F4F4F4", S: "#E8B48F" })
    readonly property var colors: Object.assign({}, base, Pack.suitColors)
    onColorsChanged: requestPaint()

    // running: two frames swapped quickly while pose is "swing"
    property int frame: 0
    Timer {
        interval: 60
        repeat: true
        running: root.pose === "swing" && root.visible
        onTriggered: { root.frame = 1 - root.frame; root.requestPaint(); }
    }

    // all drawn facing right; mirrored for dir -1
    readonly property var poses: ({
        stand: [
            "....RRR....",
            "...RRRRR...",
            "...RYRRSS..",
            "....RSSS...",
            ".....RR....",
            "...RRRRRR..",
            "..R.RWYR.R.",
            "..R.RYWR.R.",
            "..S.RRRR.S.",
            "....RDDR...",
            "....RR.RR..",
            "....RR.RR..",
            "....RR.RR..",
            "....DD.DD..",
            "...DDD.DDD."
        ],
        run1: [
            "......RRR..",
            ".....RRRRR.",
            ".....RYRRSS",
            "......RSSS.",
            ".....RRR...",
            "..SRRRRWYR.",
            "....RRRYWRR",
            "....RRRRR.S",
            "....RDDRR..",
            "...RRR.RRR.",
            "..RR.....RR",
            ".RR.......D",
            "DD........D",
            "D..........",
            "..........."
        ],
        run2: [
            "......RRR..",
            ".....RRRRR.",
            ".....RYRRSS",
            "......RSSS.",
            ".....RRR...",
            "....RRRWYR.",
            "...RRRRYWR.",
            "...S.RRRRRS",
            ".....RDDR..",
            ".....RRRR..",
            "......RRR..",
            ".....RR.RR.",
            "....RR...DD",
            "...DD......",
            "..........."
        ],
        skid: [
            "...RRR.....",
            "..RRRRR....",
            "..RYRRSS...",
            "...RSSS....",
            "....RR.....",
            "...RRRRR...",
            "..RRWYRRS..",
            ".S.RYWR....",
            "...RRRR....",
            "...RDDR....",
            "...RR.RR...",
            "..RR...RR..",
            ".RR.....RR.",
            "DD...Y..DDD",
            "..Y.Y.Y...."
        ]
    })

    onPaint: {
        const rows = pose === "swing" ? poses["run" + (frame + 1)] : pose === "land" ? poses.skid : poses.stand;
        const ctx = getContext("2d"), px = width / 11, py = height / 15;
        ctx.reset();
        for (let y = 0; y < rows.length; y++)
            for (let x = 0; x < rows[y].length; x++) {
                const c = rows[y][x];
                if (c === ".") continue;
                const col = dir < 0 ? 10 - x : x;
                ctx.fillStyle = colors[c];
                ctx.fillRect(Math.floor(col * px), Math.floor(y * py), Math.ceil(px), Math.ceil(py));
            }
    }
    onDirChanged: requestPaint()
}
