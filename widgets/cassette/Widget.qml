import QtQuick
import qs.core
import qs.ui
import qs.services

// Кассета. Сколько сыграно, видно по толщине катушек. Рука на катушке перематывает, новая песня: другая сторона.
Widget {
    id: root
    readonly property bool sample: demo && !Players.has
    readonly property bool low: gh === 1
    property string title: sample ? L.t("Ночной поезд") : Players.title
    property string shownTitle: title
    property string shownArtist: ""
    property bool sideB: false
    readonly property string artist: sample ? L.t("Город точек") : Players.artist
    function swap() { shownTitle = title; shownArtist = artist; sideB = !sideB; }
    onArtistChanged: if (!flip.running) shownArtist = artist
    Component.onCompleted: shownArtist = artist
    onTitleChanged: if (alive) flip.restart(); else swap()
    Watch { target: Players; active: root.live }
    SequentialAnimation {
        id: flip
        NumberAnimation { target: turn; property: "angle"; to: 90; duration: Motion.ms(Motion.normalMs); easing.type: Easing.InQuad }
        ScriptAction { script: { root.swap(); turn.angle = -90; Sfx.play("drop"); } }
        NumberAnimation { target: turn; property: "angle"; to: 0; duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    }
    HoverHandler { id: over; enabled: root.live }        // и с выключенной живостью: по наведению выходят «назад» и «дальше»
    Spring { id: soft; kind: Motion.gentle; to: over.hovered && root.alive ? 1 : 0; eps: 0.004 }
    Item {
        id: shell
        readonly property real space: root.mat === "air" ? 0 : root.low ? Theme.s : Theme.m
        height: parent.height - space * 2; width: Math.min(parent.width - space * 2, height * (root.low ? 2.3 : 1.62)); anchors.centerIn: parent
        transform: Rotation { id: turn; origin.x: shell.width / 2; origin.y: shell.height / 2; axis { x: 0; y: 1; z: 0 } }
        readonly property real full: height * (root.low ? 0.29 : 0.285)
        readonly property real hub: full * 0.36
        readonly property real gap: width * (root.low ? 0.23 : 0.25)
        readonly property real cy: height * (root.low ? 0.60 : 0.565)
        ShaderEffect {
            id: tape
            anchors.fill: parent
            layer.enabled: Theme.glitch > 0.01; layer.effect: Fringe { gap: tape.pitch * 0.22 * Math.min(1.5, Glitch.power); row: tape.pitch }
            property real pitch: root.low ? 5 : 7
            property real square: 1 - Theme.dots.round
            property real big: Theme.dots.size
            property real played: { const p = root.sample ? 0.35 : Players.length > 0 ? (l.held ? l.shownAt : r.held ? r.shownAt : Players.position) / Players.length : 0; return Math.max(0, Math.min(1, p)); }
            property real hub: shell.hub
            property real full: shell.full
            property real turnA: -(l.angle + r.scrub * 18) * Math.PI / 180
            property real turnB: -(r.angle + l.scrub * 18) * Math.PI / 180
            property real push: soft.value
            property vector2d px: Qt.vector2d(width, height)
            property vector2d spotA: Qt.vector2d(shell.width / 2 - shell.gap, shell.cy)
            property vector2d spotB: Qt.vector2d(shell.width / 2 + shell.gap, shell.cy)
            property vector2d cursor: Qt.vector2d(over.point.position.x - shell.x, over.point.position.y - shell.y)
            property color ink: root.ink
            property color accent: root.mark
            fragmentShader: Qt.resolvedUrl("../../ui/shaders/tape.frag.qsb")
        }
        // Полная катушка крутится медленнее пустой, как в настоящей
        component Wheel: Vinyl { property real wound: 0; blank: true; width: shell.full * 2; height: width; y: shell.cy - shell.full; alive: root.alive; ambient: root.ambient; rate: 20 + 34 * (1 - wound) }
        Wheel { id: l; x: shell.width / 2 - shell.gap - shell.full; wound: 1 - tape.played }
        Wheel { id: r; x: shell.width / 2 + shell.gap - shell.full; wound: tape.played }
        Item {
            id: label
            x: tape.pitch * (root.low ? 3 : 3.4); y: tape.pitch * (root.low ? 1.6 : 2.4); width: parent.width - x * 2; height: root.low ? 18 : 42
            Txt { id: ab; kind: "mono"; strong: true; color: root.mark; font.pixelSize: root.low ? Theme.tS : Theme.tL; text: root.sideB ? "B" : "A"; height: root.low ? 18 : 24 }
            Txt { x: ab.width + Theme.s; width: parent.width - x - (time.visible ? time.width + Theme.s : 0); height: ab.height; strong: true; color: root.ink; font.pixelSize: root.low ? Theme.tS : Theme.tM; text: root.shownTitle }
            Txt { visible: !root.low; x: ab.width + Theme.s; y: 22; width: parent.width - x; height: 18; color: root.ink2; font.pixelSize: Theme.tS; text: root.shownArtist }
            Txt { id: time; visible: Players.length > 0; anchors.right: parent.right; height: ab.height; kind: "mono"; color: root.ink2; font.pixelSize: Theme.tS; text: Players.time(l.held ? l.shownAt : r.held ? r.shownAt : Players.position) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: shell.cy - height / 2; spacing: 0; enabled: Players.has
            Btn { anchors.verticalCenter: parent.verticalCenter; size: root.low ? 28 : 38; icon: Players.playing ? "pause" : "play"; look: Players.playing ? "accent" : "solid"; onClicked: Players.toggle() }
        }
        // Перейти к другой песне можно углами корпуса
        component Corner: Btn { visible: !root.low && opacity > 0.01; opacity: over.hovered && Players.has ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } size: 34; look: "ghost"; ink: root.ink; y: shell.height - height - tape.pitch * 1.8 }
        Corner { x: tape.pitch * 1.4; icon: "prev"; onClicked: Players.prev() }
        Corner { x: shell.width - width - tape.pitch * 1.4; icon: "next"; onClicked: Players.next() }
    }
}
