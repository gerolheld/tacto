import QtQuick
import qs.core

// Полоса прогресса из точек. Последняя горящая красная.
DotGrid {
    id: root
    property real value: 0
    property bool head: true
    property real pitch: 7
    cols: Math.max(4, Math.floor(width / pitch)); rows: 1
    cell: width / cols; implicitHeight: cell; height: cell
    offColor: Theme.control
    sweep: 1; duration: Motion.slowMs
    Guise { id: face; anchors.fill: parent; part: "Bar"; host: root }
    drawn: !face.ok
    frame: { const n = cols, k = Math.round(Math.max(0, Math.min(1, value)) * n), o = []; for (let i = 0; i < n; i++) o.push(i < k ? (head && i === k - 1 ? 3 : 1) : 0); return o; }
}
