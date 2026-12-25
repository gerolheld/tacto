import QtQuick
import qs.core
import qs.ui
import qs.services

// Спектр: каждый столбик точек это своя высота звука, красная точка помнит недавнюю вершину.
Widget {
    id: root
    Watch { target: Players; active: root.live }
    Viz {
        anchors.fill: parent; anchors.margins: root.mat === "air" ? 0 : Theme.l
        mode: root.o.face === "mid" ? "mid" : "up"; pitch: [7, 10, 14][Number(root.o.grain ?? 1)] ?? 10
        live: root.live; alive: root.alive; demo: root.demo; moving: root.awake; ink: root.ink; accent: root.mark; off: root.off
    }
    TapHandler { onTapped: { Players.toggle(); Sfx.play("press"); } }
}
