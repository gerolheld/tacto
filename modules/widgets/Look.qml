import QtQuick
import qs.core
import qs.services

// Виджет, каким он будет на столе, уменьшенный под отведённое место. На мышь не отвечает.
Item {
    id: root
    readonly property bool posing: true
    property string type: ""
    property var size: null          // [ширина, высота] в ячейках, иначе обычный размер
    property var o: ({})
    property bool lively: false      // движется, иначе стоит
    property real most: 1            // крупнее не рисовать
    readonly property var kind: Widgets.types[type] ?? null
    readonly property var dims: size ?? kind?.start ?? kind?.sizes[0] ?? [1, 1]
    readonly property real cell: Settings.v.widgets_cell
    readonly property real gap: Settings.v.widgets_gap
    // Пружины, чтобы смена размера в настройках была видна движением
    Spring { id: ww; to: root.dims[0] * (root.cell + root.gap) - root.gap; eps: 0.1 }
    Spring { id: hh; to: root.dims[1] * (root.cell + root.gap) - root.gap; eps: 0.1 }
    Component.onCompleted: { ww.jump(ww.to); hh.jump(hh.to); }
    // Данные успевают прийти, потом показ засыпает
    Timer { id: first; interval: 1800; running: true }
    Face {
        enabled: false; anchors.centerIn: parent; width: ww.value; height: hh.value; scale: Math.min(root.most, root.width / width, root.height / height)
        type: root.type; w: ({ type: root.type, w: root.dims[0], h: root.dims[1], o: root.o }); cell: root.cell; gap: root.gap; live: root.lively || first.running; awake: root.lively; show_: true
    }
}
