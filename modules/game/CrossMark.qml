import QtQuick
import qs.core

// Сам прицел. Рисуется прямоугольниками по целым точкам, поэтому не мылится. Один на экран, оверлей и настройки.
Item {
    id: root
    property string shape: Settings.v.cross_shape
    property color color: Settings.v.cross_color
    property real size: Settings.v.cross_size
    property real thick: Settings.v.cross_thick
    property bool rim: Settings.v.cross_rim
    // Чётный размер: середина окна тогда попадает ровно в середину экрана
    readonly property int box: 2 * Math.ceil(Math.max(size, thick * 2 + 4) / 2) + 6
    implicitWidth: box; implicitHeight: box
    Spring { id: sz; kind: Motion.snap; to: root.size; eps: 0.05 }
    Spring { id: th; kind: Motion.snap; to: root.thick; eps: 0.02 }
    // Смена формы: прежняя сжимается, новая распрямляется. Прервать можно в любой миг
    property string shown: shape
    Spring { id: pop; kind: Motion.snap; to: root.shape === root.shown ? 1 : 0; eps: 0.02; onSettled: if (root.shape !== root.shown) root.shown = root.shape }
    readonly property var bits: {       // [x, y, ширина, высота, круглая] от середины
        const s = Math.max(1, sz.value), t = Math.max(1, th.value), a = (s - Math.max(4, s * 0.3)) / 2, g = s / 2 - a;
        switch (shown) {
        case "dot": { const d = Math.max(t + 1, s / 3); return [[-d / 2, -d / 2, d, d, true]]; }
        case "ring": return [[-t / 2, -t / 2, t, t, t > 3]];
        case "gap": return [[-s / 2, -t / 2, a, t], [g, -t / 2, a, t], [-t / 2, -s / 2, t, a], [-t / 2, g, t, a]];
        case "tee": return [[-s / 2, -t / 2, a, t], [g, -t / 2, a, t], [-t / 2, g, t, a]];
        default: return [[-s / 2, -t / 2, s, t], [-t / 2, -s / 2, t, s]];
        }
    }
    Item {
        width: root.box; height: root.box; anchors.centerIn: parent; scale: 0.4 + 0.6 * pop.value; opacity: Math.max(0, Math.min(1, pop.value))
        component Bit: Rectangle {
            required property var modelData
            property real grow: 0
            x: Math.floor(root.box / 2 + modelData[0]) - grow; y: Math.floor(root.box / 2 + modelData[1]) - grow
            width: Math.max(1, Math.round(modelData[2])) + grow * 2; height: Math.max(1, Math.round(modelData[3])) + grow * 2; radius: modelData[4] ? width / 2 : 0; antialiasing: !!modelData[4]
            color: grow ? Theme.alpha(Theme.pitch, 0.75) : root.color
            Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        }
        component Ring: Rectangle { property real grow: 0; anchors.centerIn: parent; visible: root.shown === "ring"; width: 2 * Math.round(sz.value / 2) + grow * 2; height: width; radius: width / 2; color: Theme.clear; border.width: Math.max(1, Math.round(th.value)) + grow * 2; border.color: grow ? Theme.alpha(Theme.pitch, 0.75) : root.color }
        Repeater { model: root.rim ? root.bits : []; Bit { grow: 1 } }
        Ring { visible: root.rim && root.shown === "ring"; grow: 1 }
        Repeater { model: root.bits; Bit {} }
        Ring {}
    }
}
