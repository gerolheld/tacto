import QtQuick
import qs.core

// Появление списка по очереди: сдвиг и проявление. order задаёт очередь, show можно менять.
Item {
    id: root
    default property alias content: box.data
    property int order: 0
    property bool show: true
    property real dx: 0
    property real dy: 14
    property bool _go: false
    readonly property real k: s.value
    implicitWidth: box.childrenRect.width
    implicitHeight: box.childrenRect.height
    Component.onCompleted: _start()
    onShowChanged: _start()
    function _start() { if (show && Motion.on) { wait.interval = Math.min(12, order) * Motion.ms(Motion.staggerMs); wait.restart(); } else { wait.stop(); _go = show; } }
    Timer { id: wait; onTriggered: root._go = root.show }
    Spring { id: s; kind: Motion.space; to: root._go ? 1 : 0; eps: 0.002 }
    Item {
        id: box
        width: root.width; height: root.height
        opacity: Math.max(0, Math.min(1, s.value * 1.4))
        transform: Translate { x: (1 - s.value) * root.dx; y: (1 - s.value) * root.dy }
    }
}
