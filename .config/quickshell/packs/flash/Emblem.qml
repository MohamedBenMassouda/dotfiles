import QtQuick
import qs

// Flash pack lock emblem (drawn for this pack): a lightning bolt across a light
// disc with a suit-coloured ring. `open` (1..0, set by LockContent.qml) is how
// charged it is: it dims while the password is checked, sparks now and then.
Canvas {
    id: root

    property real open: 1
    readonly property var colors: Object.assign({ R: "#C8102E", D: "#7A0A1C", Y: "#F2B705", W: "#F4F4F4" }, Pack.suitColors)

    implicitWidth: 170
    implicitHeight: 210
    onOpenChanged: requestPaint()
    onColorsChanged: requestPaint()
    onWidthChanged: requestPaint()

    Behavior on open {
        NumberAnimation { duration: 140; easing.type: Easing.OutQuad }
    }

    // a quick flicker every few seconds (only while fully charged)
    Timer {
        interval: 4300
        running: root.visible
        repeat: true
        onTriggered: if (root.open === 1) spark.start()
    }
    SequentialAnimation {
        id: spark
        NumberAnimation { target: root; property: "open"; to: 0.3; duration: 40 }
        NumberAnimation { target: root; property: "open"; to: 1; duration: 60 }
        NumberAnimation { target: root; property: "open"; to: 0.5; duration: 40 }
        NumberAnimation { target: root; property: "open"; to: 1; duration: 90 }
    }

    // same bolt as Mascot.qml, in a 0..1 box
    readonly property var bolt: [[0.62, 0.02], [0.22, 0.54], [0.47, 0.54], [0.34, 0.98], [0.80, 0.40], [0.54, 0.40], [0.74, 0.02]]

    onPaint: {
        const ctx = getContext("2d");
        const s = Math.min(width, height), cx = width / 2, cy = height / 2, r = s * 0.40;
        ctx.reset();

        ctx.beginPath();                                   // ring
        ctx.arc(cx, cy, r, 0, 2 * Math.PI);
        ctx.fillStyle = colors.R;
        ctx.fill();
        ctx.beginPath();                                   // disc
        ctx.arc(cx, cy, r * 0.84, 0, 2 * Math.PI);
        ctx.fillStyle = colors.W;
        ctx.fill();

        // bolt: taller than the disc, so it breaks out of the ring top and bottom
        const bw = s * 0.62, bh = s * 0.98, bx = cx - bw / 2, by = cy - bh / 2;
        const path = () => {
            ctx.beginPath();
            ctx.moveTo(bx + bolt[0][0] * bw, by + bolt[0][1] * bh);
            for (const p of bolt.slice(1)) ctx.lineTo(bx + p[0] * bw, by + p[1] * bh);
            ctx.closePath();
        };
        ctx.globalAlpha = 0.35 + 0.65 * open;
        ctx.shadowColor = colors.Y;                        // glow, stronger when charged
        ctx.shadowBlur = 18 * open;
        path();
        ctx.fillStyle = colors.Y;
        ctx.fill();
        ctx.shadowBlur = 0;
        ctx.globalAlpha = 1;
        path();
        ctx.strokeStyle = colors.D;
        ctx.lineWidth = Math.max(1.5, s * 0.015);
        ctx.lineJoin = "round";
        ctx.stroke();
    }
}
