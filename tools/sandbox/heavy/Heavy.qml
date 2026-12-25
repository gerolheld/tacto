import QtQuick
import QtQuick.Window

// Поддельная игра для проверки нагрузки: tools/box heavy [шаги]. Класс окна org.qt-project.qml, его добавляют в perf.apps песочницы
Window {
    id: win
    visible: true; visibility: Window.FullScreen; color: "black"; title: "Тяжёлая игра"; flags: Qt.Window
    property real t: 0
    FrameAnimation { running: true; onTriggered: { win.t = (win.t + frameTime) % 100; win.n++; } }
    property int n: 0
    Timer { interval: 2000; repeat: true; running: true; onTriggered: { console.log("кадров в секунду", win.n / 2); win.n = 0; } }
    ShaderEffect { anchors.fill: parent; property real time: win.t; property real work: Number(Qt.application.arguments[Qt.application.arguments.length - 1]) || 400; fragmentShader: "heavy.frag.qsb" }
}
