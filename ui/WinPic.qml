import QtQuick
import qs.core

// Картинка со скруглением и рамкой из чужого элемента: копия окна или фона. of должен быть слоем (layer.enabled).
ShaderEffect {
    property var of: null
    property var src: null              // пока картинки нет, остаётся прежняя: шейдер без картинки ругается в журнал
    onOfChanged: if (of) src = of
    Component.onCompleted: if (of) src = of
    property real radius: 0
    property real rim: 0
    property color line: Theme.line
    property real fade: 0
    property vector2d px: Qt.vector2d(width, height)
    fragmentShader: Qt.resolvedUrl("shaders/winpic.frag.qsb")
}
