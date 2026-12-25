import QtQuick
import qs.core

// Цветные следы под рисунком в «Глитче»: для layer.effect. row это высота ряда, ряды изредка сдвинуты, 0 значит не сдвигать.
ShaderEffect {
    property var source
    property real gap: 2
    property real row: 0
    property real edge: 0
    property real phase: Glitch.phase
    property real way: Theme.dark ? 1 : -1
    property vector2d px: Qt.vector2d(width, height)
    property color splitA: Theme.splitA
    property color splitB: Theme.splitB
    fragmentShader: Qt.resolvedUrl("shaders/fringe.frag.qsb")
}
