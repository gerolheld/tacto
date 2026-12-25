import QtQuick
import qs.core
import qs.ui

// Мелкие гнёзда: в тонкой панели одной ниткой, в деталях в две. Пустое место в последнем ряду занимает винт.
Rectangle {
    id: box
    required property Part part
    property int count: 0
    readonly property int lanes: part.slim ? 1 : 2
    readonly property real cell: part.slim ? part.cell : (part.t - 6) / 2
    readonly property real cross: part.slim ? part.t : cell
    readonly property real pad: part.slim ? 0 : 3
    readonly property real len: Math.ceil(count / lanes) * cell + pad * 2
    default property alias cells: g.data
    x: part.vert ? 0 : part.want - len; y: part.vert ? part.want - len : 0; width: part.vert ? part.t : len; height: part.vert ? len : part.t
    radius: part.rad(part.t, 0.62); color: part.bar.face; border.width: part.bar.faceLine.a > 0 ? Theme.lineW : 0; border.color: part.bar.faceLine
    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
    Flow { id: g; x: box.pad; y: box.pad; flow: box.part.vert ? Flow.LeftToRight : Flow.TopToBottom; width: (box.part.vert ? box.part.t : box.len) - box.pad * 2 + 0.5; height: (box.part.vert ? box.len : box.part.t) - box.pad * 2 + 0.5 }
    Screw { visible: box.lanes === 2 && box.count % 2 === 1 && Theme.hardware; opacity: 0.6; turn: 35; x: box.width - 3 - (box.cell + width) / 2; y: box.height - 3 - (box.cell + height) / 2 }
}
