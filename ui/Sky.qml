import QtQuick
import qs.core

// Погода на точечном поле, отвечает курсору. Без курсора движется редкими шагами или стоит.
Item {
    id: root
    property string code: "snow"
    property bool day: true
    property bool alive: true
    property bool ambient: true
    property real cell: 9
    property color ink: Theme.text
    property color accent: Theme.accent
    property color off: Theme.dotOff
    property vector4d hole: Qt.vector4d(-99, -99, 0, 0)   // текст: x y w h в пикселях
    property point sun: Qt.point(0.76, 0.34)
    readonly property bool hovered: hov.hovered
    readonly property int cols: Math.max(4, Math.round(width / cell))
    readonly property int rows: Math.max(4, Math.round(height / cell))
    property real t: 40
    property real flash: 0
    property point _at: Qt.point(0, 0)
    HoverHandler { id: hov; enabled: root.alive; onPointChanged: { const p = point.position; if (!hovered || Math.abs(p.x - root._at.x) + Math.abs(p.y - root._at.y) < 0.5) return; root._at = p; fresh.restart(); } }
    Timer { id: fresh; interval: 1500 }       // мышь недавно двигали: лежащая мышь полной частоты не просит
    Spring { id: near; kind: Motion.gentle; to: hov.hovered ? 1 : 0; eps: 0.004 }
    Spring { id: cx; kind: Motion.gentle; to: root._at.x / Math.max(1, root.width) * root.cols; eps: 0.02 }
    Spring { id: cy; kind: Motion.gentle; to: root._at.y / Math.max(1, root.height) * root.rows; eps: 0.02 }
    readonly property bool stirred: hov.hovered && fresh.running || near.running
    FrameAnimation { running: root.alive && root.stirred; onTriggered: root.t += Math.min(frameTime, 0.04) }
    // Замирает плавно: шаг времени тает, потом кадров нет совсем
    property real pace: ambient ? 1 : 0
    Behavior on pace { NumberAnimation { duration: Motion.ms(Motion.slowMs * 4); easing.type: Easing.OutQuad } }
    Timer { running: root.pace > 0.01 && root.alive && !root.stirred; repeat: true; interval: 100; onTriggered: root.t += 0.1 * root.pace }
    TapHandler { enabled: root.alive && root.code === "storm"; onTapped: { bolt.restart(); Sfx.play("press"); } }
    SequentialAnimation { id: bolt; NumberAnimation { target: root; property: "flash"; from: 1; to: 0.4; duration: Motion.ms(Motion.fastMs) } NumberAnimation { target: root; property: "flash"; from: 1; to: 0; duration: Motion.ms(Motion.slowMs) } }
    ShaderEffect {
        anchors.fill: parent
        property real t: root.t
        property real kind: Math.max(0, ["clear", "partly", "cloud", "fog", "rain", "snow", "storm"].indexOf(root.code))
        property real day: root.day ? 1 : 0
        property real push: near.value
        property real flash: root.flash
        property real dotSize: Theme.dots.size
        property real offSize: Theme.dots.off * 0.8
        property real square: 1 - Theme.dots.round
        property vector2d grid: Qt.vector2d(root.cols, root.rows)
        property vector2d px: Qt.vector2d(width, height)
        property vector2d cursor: Qt.vector2d(cx.value, cy.value)
        property vector2d sun: Qt.vector2d(root.sun.x * root.cols, root.sun.y * root.rows)
        property vector4d hole: Qt.vector4d(root.hole.x / width * root.cols, root.hole.y / height * root.rows, root.hole.z / width * root.cols, root.hole.w / height * root.rows)
        property color ink: root.ink
        property color accent: root.accent
        property color off: root.off
        fragmentShader: Qt.resolvedUrl("shaders/sky.frag.qsb")
    }
}
