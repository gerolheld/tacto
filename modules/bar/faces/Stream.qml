import QtQuick
import qs.core

// Рисует жидкость или струну вдоль края: метки, капсула подробностей и текущий стол сливаются одним контуром.
ShaderEffect {
    id: root
    property var bar
    property var drops: []               // [вдоль, вглубь, половина вдоль, половина вглубь], минус у последнего: сплошная
    property real reach: 60              // сколько места занимает вглубь
    property real wire: 0
    property real level: 3
    property real neck: 14
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real flip: bar.far ? 1 : 0
    readonly property real vert: bar.vert ? 1 : 0
    property real lw: 1.4
    readonly property real n: Math.min(20, drops.length)
    property real gain: 0
    readonly property real room: bar.room
    property real pull: 0
    property real pullAt: 0
    property real pluck: 0
    property real pluckAt: 0
    property color fill: Theme.bar
    property color edge: Theme.line
    readonly property real torn: Math.min(1, Theme.glitch) * 0.8
    readonly property color line: Theme.mix(Theme.mix(edge, Theme.rim, Theme.glass * 0.55), Theme.splitA, torn)
    readonly property color lineB: Theme.mix(Theme.mix(edge, Theme.rim, Theme.glass * 0.55), Theme.splitB, torn)
    property color lit: Theme.solid
    property vector4d litBox
    property var wave
    function m(i) { const v = k => drops[i + k] ?? [0, 0, 0, 0], a = v(0), b = v(1), c = v(2), d = v(3); return Qt.matrix4x4(a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]); }
    readonly property matrix4x4 d0: m(0)
    readonly property matrix4x4 d1: m(4)
    readonly property matrix4x4 d2: m(8)
    readonly property matrix4x4 d3: m(12)
    readonly property matrix4x4 d4: m(16)
    width: bar.vert ? Math.ceil(reach) : bar.width; height: bar.vert ? bar.height : Math.ceil(reach)
    x: bar.vert && bar.far ? bar.width - width : 0; y: !bar.vert && bar.far ? bar.height - height : 0
    fragmentShader: "../../../ui/shaders/flow.frag.qsb"
}
