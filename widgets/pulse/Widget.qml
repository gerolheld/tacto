import QtQuick
import qs.core
import qs.ui
import qs.services

// Пульс: басы внизу круга, высокие наверху. Обложка вздрагивает от ударов, щелчок ставит на паузу.
Widget {
    id: root
    round: gw === gh
    readonly property real side: Math.min(width, height) - (mat === "air" ? 0 : Theme.l * 2)
    readonly property bool art: o.core !== "none"
    Watch { target: Players; active: root.live }
    Viz {
        id: viz
        width: root.side; height: root.side; anchors.centerIn: parent
        mode: "ring"; pitch: root.gw > 1 ? 9 : 7; hole: root.side * (root.art ? 0.23 : 0.07)
        live: root.live; alive: root.alive; demo: root.demo; moving: root.awake; ink: root.ink; accent: root.mark; off: root.off
    }
    Spring { id: thump; paced: true; kind: Motion.snap; to: 0; eps: 0.004 }
    Connections { target: Cava; enabled: root.live && root.art; function onBeatsChanged() { thump.kick(1.6); } }
    Item {
        visible: root.art; anchors.centerIn: parent; width: root.side * 0.36; height: width; scale: (1 + thump.value) * (tap.pressed ? 0.93 : 1)
        Behavior on scale { enabled: !thump.running; NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        Cover { side: parent.width; radius: side / 2; source: Players.art; px: 200 }
        Rectangle {
            anchors.fill: parent; radius: width / 2; color: Theme.alpha(Theme.scrim, 0.9); opacity: Players.has && (viz.hovered || !Players.playing) ? 1 : 0; visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
            Icon { anchors.centerIn: parent; name: Players.playing ? "pause" : "play"; size: Math.min(30, parent.width * 0.42); color: Theme.inkAccent; accent: false }
        }
    }
    TapHandler { id: tap; onTapped: { Players.toggle(); Sfx.play("press"); } }
}
