import QtQuick
import qs

// Flash pack corner: speed streaks with a small lightning crack, drawn for this pack.
// Put it in a corner of a card / island; `corner` picks which:
// 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right.
Canvas {
    id: root

    property int corner: 0
    property color color: Qt.alpha(Pack.suitColors.Y ?? Theme.accent, 0.6)

    implicitWidth: 26
    implicitHeight: 26
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()

    // mirror the drawing (made for top-left) into the chosen corner
    transform: Scale {
        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: root.corner === 1 || root.corner === 3 ? -1 : 1
        yScale: root.corner >= 2 ? -1 : 1
    }

    onPaint: {
        const ctx = getContext("2d"), L = width;
        ctx.reset();
        ctx.strokeStyle = color;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        // speed streaks along the top edge, shorter further down
        ctx.lineWidth = 1;
        ctx.beginPath();
        for (const [y, len] of [[0.08, 1.0], [0.22, 0.7], [0.36, 0.42]]) {
            ctx.moveTo(0, y * L);
            ctx.lineTo(len * L, y * L);
        }
        // a lightning crack down the left edge
        ctx.moveTo(0.08 * L, 0.04 * L);
        ctx.lineTo(0.20 * L, 0.38 * L);
        ctx.lineTo(0.06 * L, 0.52 * L);
        ctx.lineTo(0.16 * L, 0.92 * L);
        ctx.stroke();
    }
}
