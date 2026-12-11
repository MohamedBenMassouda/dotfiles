import QtQuick
import qs

// Flash pack mascot: a lightning bolt (drawn for this pack), scales to any size.
// Used by the bar button (MascotButton.qml), which sets `color` on hover.
Canvas {
    id: root

    property color color: Pack.suitColors.Y ?? Pack.color

    implicitWidth: 18
    implicitHeight: 18
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    // bolt outline in a 0..1 box: top edge, down to a notch, out, down to the tip, back
    readonly property var bolt: [[0.62, 0.02], [0.22, 0.54], [0.47, 0.54], [0.34, 0.98], [0.80, 0.40], [0.54, 0.40], [0.74, 0.02]]

    onPaint: {
        const ctx = getContext("2d"), w = width, h = height;
        ctx.reset();
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.moveTo(bolt[0][0] * w, bolt[0][1] * h);
        for (const p of bolt.slice(1)) ctx.lineTo(p[0] * w, p[1] * h);
        ctx.closePath();
        ctx.fill();
    }
}
