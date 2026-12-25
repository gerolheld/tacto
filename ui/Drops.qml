import QtQuick
import qs.core

// Капли: формы рядом стекаются, при отдалении перемычка тянется и рвётся. Рисует заливку, рамку и стекло сразу за всех,
// сами формы в это время прозрачные. Форма: [x, y, ширина, высота, скругление, доля второго цвета, вязкость с прежними].
// Вязкость 0 значит «не липнет», 20 даёт толстую перемычку. Работает там, где Theme.wet, форм не больше 16.
ShaderEffect {
    id: root
    property var shapes: []
    property color fill: Theme.panel
    property color fill2: Theme.solid
    property color line: Theme.line
    property color rim: Theme.rim
    property color glint: Theme.glint
    property real lw: Theme.lineW
    property real glass: Theme.glass
    property real hot: 0
    property vector2d cursor: Qt.vector2d(0, 0)
    readonly property real count: Math.min(16, shapes.length)
    readonly property vector2d px: Qt.vector2d(width, height)
    function _pack(from, edge) {
        const m = [];
        for (let i = from; i < from + 4; i++) { const s = shapes[i]; if (!s) m.push(0, 0, 0, 0); else if (edge) m.push(s[4], s[5] ?? 0, s[6] ?? 0, 0); else m.push(s[0] + s[2] / 2, s[1] + s[3] / 2, s[2] / 2, s[3] / 2); }
        return Qt.matrix4x4(m);
    }
    readonly property matrix4x4 a0: _pack(0, false)
    readonly property matrix4x4 a1: _pack(4, false)
    readonly property matrix4x4 a2: _pack(8, false)
    readonly property matrix4x4 a3: _pack(12, false)
    readonly property matrix4x4 e0: _pack(0, true)
    readonly property matrix4x4 e1: _pack(4, true)
    readonly property matrix4x4 e2: _pack(8, true)
    readonly property matrix4x4 e3: _pack(12, true)
    // Вязкость по зазору: вплотную густо, дальше far капли уже врозь
    function pull(gap, far, most) { return most * Math.max(0, Math.min(1, 1 - (gap - 1) / Math.max(1, far - 1))); }
    fragmentShader: Qt.resolvedUrl("shaders/goo.frag.qsb")
}
