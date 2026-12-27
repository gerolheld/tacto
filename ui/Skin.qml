import QtQuick
import qs.core
import qs.services

// Подложка виджета. mat: card, dark, mesh (перфорация), metal, white, red, air (только тень). shape: какие углы.
Item {
    id: root
    property string mat: "card"
    property string shape: "card"
    property real strength: 1
    property bool alive: true
    property bool hovered: false
    property point at: Qt.point(0, 0)
    readonly property real small: Math.min(width, height)
    readonly property real corner: radii.x
    readonly property vector4d radii: {
        const L = Math.min(Theme.radiusL, small / 2), p = Theme.pill(small), s = Theme.radiusS * 0.6, o = Theme.radiusM + small * 0.14 * Theme.round;
        return shape === "round" ? Qt.vector4d(p, p, p, p) : shape === "soft" ? Qt.vector4d(o, o, o, o) : shape === "sharp" ? Qt.vector4d(s, s, s, s) : shape === "leaf" ? Qt.vector4d(L, p, L, L) : shape === "drop" ? Qt.vector4d(p, p, s, p) : shape === "arch" ? Qt.vector4d(p, p, L, L) : Qt.vector4d(L, L, L, L);
    }
    property point last: Qt.point(0, 0)      // где курсор был, пока гаснет свет
    onAtChanged: if (hovered) last = at
    Spring { id: glow; kind: Motion.gentle; to: root.hovered && root.alive ? 1 : 0; eps: 0.005 }
    readonly property real grow: mat === "air" ? 44 : 0
    ShaderEffect {
        id: fx
        anchors.fill: parent; anchors.margins: -root.grow
        property real kind: root.mat === "mesh" ? 1 : root.mat === "metal" ? 2 : root.mat === "air" ? 3 : 0
        property real lineW: root.mat === "white" || root.mat === "red" ? 0 : Theme.lineW
        property real hot: glow.value
        property real pitch: 9
        property real square: 1 - Theme.dots.round
        property real reach: 95
        // Подложку уплотнили ради чтения: и края у неё круче, иначе дата внизу попала бы на прозрачное
        property real feather: Math.min(Wall.firm ? 40 : 100, Math.min(width, height) / 2)
        Behavior on feather { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        property vector2d px: Qt.vector2d(width, height)
        property vector2d cursor: Qt.vector2d(root.last.x, root.last.y)
        property vector4d radii: root.mat === "air" ? Qt.vector4d(feather, feather, feather, feather) : root.radii
        property color base: Theme.alpha(root.mat === "white" ? Theme.mix(Theme.solid, Theme.base, 0.04) : root.mat === "red" ? Theme.accent : root.mat === "dark" ? Theme.bar : root.mat === "metal" ? Theme.raised : root.mat === "air" ? Wall.air : Theme.card, root.mat === "air" ? Wall.shade : root.mat === "white" || root.mat === "red" ? 1 : root.strength)
        property color line: Theme.line
        property color ink: root.mat === "white" ? Theme.inkSolid : root.mat === "red" ? Theme.inkAccent : Theme.text
        Behavior on base { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
        Behavior on radii { PropertyAnimation { duration: Motion.ms(Motion.slowMs) } }
        fragmentShader: Qt.resolvedUrl("shaders/skin.frag.qsb")
    }
    Coat { visible: root.mat !== "air"; paint: fx.base; radii: root.radii }
    Glass { coated: false; told: root.hovered && root.alive; spot: root.last; radii: root.radii; strength: root.mat === "card" || root.mat === "dark" || root.mat === "metal" ? 1 : 0 }
}
