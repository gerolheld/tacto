import QtQuick
import qs.core

// Поле точек во весь экран. wave(x, y) пускает по нему волну, в покое ничего не перерисовывается.
ShaderEffect {
    id: field
    property real t: 1
    property real cell: 24
    property real square: 1 - Theme.dots.round
    property real size: 0.2
    property vector2d px: Qt.vector2d(width, height)
    property vector2d origin: Qt.vector2d(0, 0)
    property color base: Theme.base
    property color dot_: Theme.alpha(Theme.text, 0.42)
    property color hot: Theme.accent
    fragmentShader: Qt.resolvedUrl("shaders/field.frag.qsb")
    function wave(x, y) { if (!Motion.on) return; origin = Qt.vector2d(x, y); run.restart(); }
    NumberAnimation { id: run; target: field; property: "t"; from: 0; to: 1; duration: Motion.ms(1300); easing.type: Easing.OutSine }
}
