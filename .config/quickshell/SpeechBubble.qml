import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs

// Speech bubble next to a desktop figure (DesktopMascot.qml, DesktopRunner.qml):
// a line from the pack, then the time, the next calendar event and the battery.
// Sits beside `target`, on its left when there's no room on the right.
Rectangle {
    id: bubble

    required property Item target
    property string quip: ""
    property real boundsWidth: parent ? parent.width : 0

    readonly property bool leftSide: target.x + target.width + width + 20 > boundsWidth
    x: leftSide ? target.x - width - 10 : target.x + target.width + 10
    y: Math.min(target.y + 6, (parent ? parent.height : 1e6) - height - 4)   // stays on screen
    width: Math.min(360, Math.max(quipText.implicitWidth, infoText.implicitWidth) + 24)
    height: col.implicitHeight + 16
    radius: Theme.radius
    color: Theme.popup
    border.color: Pack.on ? (Pack.suitColors.R ?? Pack.color) : Theme.accent
    border.width: Theme.border

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property string info: {
        const parts = [Qt.formatTime(clock.date, "HH:mm")];
        const next = Globals.events.find(e => !e.allDay && Date.parse(e.start) > clock.date.getTime());
        if (next) {
            const mins = Math.round((Date.parse(next.start) - clock.date.getTime()) / 60000);
            parts.push(next.title + (mins < 60 ? " in " + mins + " min" : " at " + next.start.slice(11, 16)));
        }
        const b = UPower.displayDevice;
        if (b.isLaptopBattery) parts.push(Math.round(b.percentage * 100) + "%" + (UPower.onBattery ? "" : " ⚡"));
        return parts.join("  ·  ");
    }

    Column {
        id: col
        anchors.centerIn: parent
        width: parent.width - 24
        spacing: 4

        Text {
            id: quipText
            width: parent.width
            visible: text !== ""
            text: bubble.quip
            wrapMode: Text.WordWrap
            color: Theme.foreground
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
        }
        Text {
            id: infoText
            width: parent.width
            text: bubble.info
            wrapMode: Text.WordWrap
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
        }
    }
}
