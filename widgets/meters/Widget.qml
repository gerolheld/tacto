import QtQuick
import qs.core
import qs.ui
import qs.services

// Два стрелочных прибора: левый и правый канал. В маленьком один общий. Щелчок ставит музыку на паузу.
Widget {
    id: root
    round: false
    readonly property bool one: gw === 1 && gh === 1
    readonly property bool stack: gh > gw
    readonly property real pad: mat === "air" ? 2 : Theme.m
    Watch { target: Levels; active: root.live && root.life !== "off" && Motion.on }
    property var play: [0.55, 0.7]      // показ в меню
    Timer { running: root.demo && root.awake && !Levels.on; interval: 260; repeat: true; onTriggered: root.play = [0.3 + Math.random() * 0.6, 0.3 + Math.random() * 0.6] }
    function lvl(i) { return demo && !Levels.on ? play[i] : one ? Math.max(Levels.left, Levels.right) : i ? Levels.right : Levels.left; }
    component Dial: Item {
        id: d
        property int side: 0
        readonly property real level: root.lvl(side)
        readonly property real sweep: 104
        readonly property real dot: Math.max(2.2, Math.min(5.5, rad * 0.052))
        readonly property real rad: Math.min(width * 0.53, height * 0.80)
        readonly property point hub: Qt.point(width / 2, (height + rad) / 2 - dot)
        property bool hot: false        // лампа перегруза держится полсекунды
        onLevelChanged: if (level > 0.93) { hot = true; cool.restart(); }
        Timer { id: cool; interval: 500; onTriggered: d.hot = false }
        Spring { id: arm; paced: true; kind: ({ k: 210, z: 0.62 }); to: d.level; eps: 0.002 }
        Repeater {
            model: 23
            Rectangle {
                required property int index
                readonly property real k: index / 22
                readonly property real a: (-90 + (k - 0.5) * d.sweep) * Math.PI / 180
                readonly property bool major: index % 4 === 0
                readonly property bool near: Math.abs(arm.value - k) < 0.05
                width: d.dot * (major ? 1.25 : 0.72); height: width; radius: width / 2 * Theme.dots.round
                x: d.hub.x + Math.cos(a) * d.rad - width / 2; y: d.hub.y + Math.sin(a) * d.rad - height / 2
                color: k > 0.74 ? root.mark : root.ink; opacity: near ? 1 : k <= arm.value ? 0.85 : 0.4
                scale: 1 + 0.5 * Math.max(0, Math.min(1, (0.075 - Math.abs(arm.value - k)) / 0.05))      // растёт от самой стрелки, своя анимация у каждой точки не нужна
            }
        }
        Item { // стрелка из точек, к концу тоньше
            x: d.hub.x; y: d.hub.y; rotation: (Math.max(-0.02, Math.min(1.04, arm.value)) - 0.5) * d.sweep
            Repeater { model: 10; Rectangle { required property int index; width: d.dot * (1.15 - index * 0.05); height: width; radius: width / 2 * Theme.dots.round; x: -width / 2; y: -d.rad * (0.1 + index * 0.083) - width / 2; color: root.ink } }
        }
        Rectangle { width: d.dot * 3; height: width; radius: Theme.pill(width); x: d.hub.x - width / 2; y: d.hub.y - height / 2; color: root.ink }
        Rectangle { width: d.dot * 1.7; height: width; radius: width / 2 * Theme.dots.round; x: d.width / 2 + d.rad * 0.52; y: d.hub.y - height / 2; color: d.hot ? root.mark : root.off; scale: d.hot ? 1.35 : 1; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
        Txt { visible: !root.one; kind: "mono"; strong: true; color: root.ink2; font.pixelSize: Math.max(10, d.rad * 0.13); x: d.width / 2 - d.rad * 0.52 - width; y: d.hub.y - height / 2; text: d.side ? "R" : "L" }
    }
    TactileSurface { anchors.fill: parent; radius: root.corner; color: Theme.clear; hoverColor: Theme.clear; depth: 0.4; rippleColor: root.ink; onClicked: Players.toggle() }
    Grid {
        x: root.pad; y: root.pad; columns: root.stack || root.one ? 1 : 2
        Repeater { model: root.one ? 1 : 2; Dial { required property int index; side: index; width: (root.width - root.pad * 2) / (root.one || root.stack ? 1 : 2); height: (root.height - root.pad * 2) / (root.stack ? 2 : 1) } }
    }
}
