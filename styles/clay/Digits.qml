import QtQuick
import qs.core
import qs.ui

// Цифры «Пластилина»: пухлые, с бликом сверху и цветной тенью. Новая цифра шлёпается и пружинит.
Item {
    id: root
    required property var host
    readonly property var lines: String(host.text).split("\n")
    readonly property real high: height / lines.length
    TextMetrics { id: tm; font.family: Theme.fontNum; font.weight: Theme.heft(Theme.fontNum, Font.Black); font.variableAxes: Theme.axes(Theme.fontNum, Font.Black); font.pixelSize: 100; text: root.lines.reduce((a, b) => a.length >= b.length ? a : b, "") }
    readonly property real px: Math.max(6, Math.min(high * 1.24, 100 * width / Math.max(1, tm.advanceWidth) * 0.98))
    Column {
        anchors.centerIn: parent
        Repeater {
            model: root.lines.length
            Row {
                id: line
                required property int index
                anchors.horizontalCenter: parent.horizontalCenter; height: root.high
                Repeater {
                    model: (root.lines[line.index] ?? "").length
                    Item {
                        id: cell
                        required property int index
                        readonly property string ch: (root.lines[line.index] ?? "")[index] ?? ""
                        onChChanged: if (root.visible) { flat.value = 0.62; flat.to = 1; flat._go(); }
                        readonly property color tone: root.host.redChars.includes(ch) ? root.host.accentColor : root.host.onColor
                        width: ink.implicitWidth; height: line.height
                        Spring { id: flat; to: 1; kind: Motion.spring(280, 0.46); eps: 0.003 }
                        transform: Scale { origin.x: cell.width / 2; origin.y: cell.height; yScale: flat.value; xScale: 2 - flat.value }
                        component Clay: Text { anchors.centerIn: parent; text: cell.ch; font.family: Theme.fontNum; font.weight: Theme.heft(Theme.fontNum, Font.Black); font.variableAxes: Theme.axes(Theme.fontNum, Font.Black); font.pixelSize: root.px; renderType: root.px > 60 ? Text.CurveRendering : Text.QtRendering; textFormat: Text.PlainText }
                        Clay { color: Theme.alpha(cell.tone, 0.3); anchors.verticalCenterOffset: root.px * 0.06; visible: root.px > 13 }
                        Clay { id: ink; color: cell.tone }
                        Clay { visible: root.px > 20; color: Theme.alpha(Theme.dark ? Theme.base : Theme.card, 0.17); font.variableAxes: ({ wght: 330 }); anchors.verticalCenterOffset: -root.px * 0.022; anchors.horizontalCenterOffset: -root.px * 0.012 }
                    }
                }
            }
        }
    }
}
