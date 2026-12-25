import QtQuick
import qs.core

ShaderEffect {
    id: root
    property real t: 0
    property real strength: 0.5
    property real cell: 7
    property real radius: 0
    property vector2d px: Qt.vector2d(width, height)
    property vector2d origin: Qt.vector2d(0, 0)
    property color tint: Theme.text
    signal done()
    fragmentShader: Qt.resolvedUrl("shaders/ripple.frag.qsb")
    function start(x, y) { origin = Qt.vector2d(x, y); run.restart(); }
    NumberAnimation { id: run; target: root; property: "t"; from: 0; to: 1; duration: Motion.ms(Motion.slowMs * 1.25); easing.type: Easing.OutCubic; onFinished: root.done() }
}
