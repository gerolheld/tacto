import QtQuick
import qs.core
import qs.services

// Музыка точками. mode: up (столбики), mid (от середины), ring (кругом), relief (горы из последних секунд).
// Под курсором точки поднимаются холмом и без музыки. Кадры идут только со звуком и пока холм движется.
Item {
    id: root
    property string mode: "up"
    property real pitch: 10
    property real hole: 0            // радиус пустой середины у ring
    property bool live: true         // виден и можно двигаться
    property bool alive: true        // отзывается на курсор
    property bool demo: false        // показ в меню
    property bool moving: false
    property color ink: Theme.text
    property color accent: Theme.accent
    property color off: Theme.dotOff
    readonly property alias hovered: hov.hovered
    readonly property bool deep: mode === "relief"
    property point _at: Qt.point(width / 2, height / 2)
    Watch { target: Cava; active: root.live && Motion.on }
    HoverHandler { id: hov; enabled: root.alive; onPointChanged: if (hovered) root._at = point.position }
    Spring { id: soft; kind: Motion.gentle; to: root.alive && hov.hovered ? 1 : 0; eps: 0.004 }
    // Удар: волна от середины. Идёт вместе с кадрами звука, своих не просит
    property real pulse: 1
    Connections { target: Cava; enabled: root.mode === "ring"; function onBeatsChanged() { if (root.pulse > 0.35) root.pulse = 0; } }
    WaveTex { id: tex; rows: root.deep ? 22 : 1; round: root.deep; speed: root.deep ? 9 : 0; on: root.live && Motion.on; keep: root.pulse < 1; demo: root.demo; moving: root.moving; onStepped: dt => { if (root.pulse < 1) root.pulse = Math.min(1, root.pulse + dt / 0.62); } }
    Loader { anchors.fill: parent; sourceComponent: root.deep ? hills : field }
    Component {
        id: field
        ShaderEffect {
            layer.enabled: Theme.glitch > 0.01; layer.effect: Fringe { gap: root.pitch * 0.24 * Math.min(1.5, Glitch.power); row: root.pitch; edge: (height % root.pitch) / 2 }
            property var wave: tex
            property real mode: root.mode === "up" ? 0 : root.mode === "mid" ? 1 : 2
            property real pitch: root.pitch
            property real square: 1 - Theme.dots.round
            property real big: Theme.dots.size
            property real push: soft.value * 0.8
            property real hole: root.hole
            property real pulse: root.pulse
            property vector2d px: Qt.vector2d(width, height)
            property vector2d cursor: Qt.vector2d(root._at.x, root._at.y)
            property color ink: root.ink
            property color accent: root.accent
            property color off: root.off
            fragmentShader: Qt.resolvedUrl("shaders/viz.frag.qsb")
        }
    }
    Component {
        id: hills
        ShaderEffect {
            layer.enabled: Theme.glitch > 0.01; layer.effect: Fringe { gap: root.pitch * 0.20 * Math.min(1.5, Glitch.power) }
            property var wave: tex
            property real pitch: root.pitch
            property real square: 1 - Theme.dots.round
            property real big: Theme.dots.size
            property real push: soft.value * 0.8
            property real rows: tex.rows
            property real head: tex.head
            property real shift: tex.shift
            property vector2d px: Qt.vector2d(width, height)
            property vector2d cursor: Qt.vector2d(root._at.x, root._at.y)
            property color ink: root.ink
            property color accent: root.accent
            fragmentShader: Qt.resolvedUrl("shaders/relief.frag.qsb")
        }
    }
}
