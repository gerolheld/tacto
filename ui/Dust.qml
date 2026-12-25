import QtQuick
import qs.core

// Горсть точек на месте надписи: fly() осыпает их вниз, потом всё стоит и ничего не рисует.
Item {
    id: root
    property color color: Theme.text
    property int amount: 34
    property real k: 1
    function fly() { if (!Motion.on || Motion.brief) return; grains.seed = Math.random() * 90; run.restart(); }
    NumberAnimation { id: run; target: root; property: "k"; from: 0; to: 1; duration: Motion.ms(820); easing.type: Easing.OutSine } // тема:ok
    Repeater {
        id: grains
        property real seed: 0
        function rnd(i, j) { const s = Math.sin((i + 1) * 12.9898 + j * 78.233 + seed) * 43758.5453; return s - Math.floor(s); }
        model: run.running ? root.amount : 0
        Rectangle {
            required property int index
            readonly property real late: grains.rnd(index, 1) * 0.35
            readonly property real t: Math.max(0, Math.min(1, (root.k - late) / (1 - late)))
            readonly property real s: 2.4 + grains.rnd(index, 2) * 2
            width: s; height: s; radius: s / 2 * Theme.dots.round; color: root.color
            x: root.width * (index + 0.5) / root.amount + (grains.rnd(index, 3) - 0.5) * 60 * t; y: root.height * (0.25 + 0.5 * grains.rnd(index, 4)) + 90 * t * t - 26 * t * grains.rnd(index, 5)
            opacity: 1 - t * t; scale: 1 - t * 0.5
        }
    }
}
