import QtQuick
import qs.core
import qs.services

// Пластинка из точек. Крутится, пока играет музыка, под рукой перематывает: оборот это 20 секунд.
Item {
    id: root
    property var src: Players                 // откуда музыка: Players или Spotify
    property bool can: Players.has
    property bool alive: true
    property bool ambient: true
    property color ink: Theme.text
    property color accent: Theme.accent
    property real pitch: 7
    property vector4d frame: Qt.vector4d(0, 0, 0, 0)     // карточка, за край которой пластинка уходит: место угла и размер
    property real corner: -1                  // скругление карточки, меньше нуля: пластинка целая
    property real label: side * 0.15          // радиус середины
    readonly property real side: Math.min(width, height)
    property real angle: 0
    property real omega: 0                    // градусов в секунду
    property bool held: false
    property real scrub: 0                    // на сколько секунд перемотали рукой
    readonly property real shownAt: held ? Math.max(0, Math.min(root.src.length, root.src.position + scrub)) : root.src.position
    property real rate: 26                    // обычная скорость, градусов в секунду
    property bool blank: false                // только рука и вращение, рисует другой (катушки кассеты)
    readonly property real goal: root.src.playing ? rate : 0
    readonly property bool near: hov.hovered && fresh.running      // мышь рядом и недавно двигалась
    // Рядом с курсором крутится плавно, в стороне шагает 12 раз в секунду: глазу хватает, а нагрузки почти нет
    readonly property bool fluid: alive && (held || Math.abs(omega - goal) > 0.5 || near && root.src.playing)
    onFluidChanged: if (fluid) fr.start()
    property point _at: Qt.point(-999, -999)
    Timer { id: fresh; interval: 12000 }
    HoverHandler { id: hov; enabled: root.alive; onPointChanged: { const p = point.position; if (!hovered || Math.abs(p.x - root._at.x) + Math.abs(p.y - root._at.y) < 0.5) return; root._at = p; fresh.restart(); } }
    FrameAnimation { id: fr; onTriggered: { const t = Math.min(frameTime, 0.03); if (!root.held) { root.omega += (root.goal - root.omega) * Math.min(1, t * 2.2); root.angle = (root.angle + root.omega * t) % 360; } if (!root.fluid) { root.omega = root.goal; stop(); } } }
    Timer { running: root.ambient && root.alive && root.src.playing && !fr.running; repeat: true; interval: 83; onTriggered: root.angle = (root.angle + root.omega * 0.083) % 360 }
    Image { id: pic; source: root.blank ? "" : root.src.art; sourceSize: Qt.size(256, 256); width: 256; height: 256; visible: false; fillMode: Image.PreserveAspectCrop; asynchronous: !String(source).startsWith("image:") }
    ShaderEffect {
        visible: !root.blank
        width: root.side; height: root.side; anchors.centerIn: parent
        property var cover: pic
        property real side: root.side
        property vector4d frame: root.frame
        property real corner: root.corner
        property real pitch: root.pitch
        property real angle: root.angle * Math.PI / 180
        property real art: pic.status === Image.Ready ? 1 : 0
        property real tint: 0.55
        property real played: root.src.length > 0 ? root.shownAt / root.src.length : 0
        property real hole: root.label + root.pitch * 0.6
        property real square: 1 - Theme.dots.round
        property color ink: root.ink
        property color accent: root.accent
        Behavior on art { NumberAnimation { duration: Motion.ms(Motion.slowMs * 1.5) } }
        fragmentShader: Qt.resolvedUrl("shaders/disc.frag.qsb")
    }
    MouseArea {
        anchors.fill: parent; enabled: root.can; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real was: 0
        property real tick: 0
        property real at: 0
        function ang(e) { return Math.atan2(e.y - height / 2, e.x - width / 2) * 180 / Math.PI; }
        onPressed: e => { was = ang(e); tick = 0; at = Date.now(); root.scrub = 0; root.held = true; root.omega = 0; Sfx.play("press"); }
        onPositionChanged: e => {
            let d = ang(e) - was; if (d > 180) d -= 360; if (d < -180) d += 360; was = ang(e); const now = Date.now(), dt = Math.max(4, now - at) / 1000; at = now;
            root.angle += d; root.scrub += d / 360 * 20; root.omega = root.omega * 0.7 + d / dt * 0.3; tick += Math.abs(d); if (tick > 14) { tick = 0; Sfx.play("tick"); }
        }
        onReleased: { if (Math.abs(root.scrub) > 0.4 && root.src.length > 0) root.src.seek(root.shownAt / root.src.length); root.held = false; root.omega = Math.max(-900, Math.min(900, root.omega)); Sfx.play("release"); }
        onCanceled: root.held = false
        onWheel: w => { const s = w.angleDelta.y > 0 ? 5 : -5; if (root.src.length > 0) root.src.seek(Math.max(0, Math.min(1, (root.src.position + s) / root.src.length))); root.omega += s * 60; Sfx.play("tick"); }
    }
}
