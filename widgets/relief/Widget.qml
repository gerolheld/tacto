import QtQuick
import qs.core
import qs.ui
import qs.services

// Рельеф: ближний хребет играет сейчас, остальные это прошлые мгновения.
Widget {
    id: root
    Watch { target: Players; active: root.live }
    Viz {
        anchors.fill: parent; anchors.margins: root.mat === "air" ? 0 : Theme.l
        mode: "relief"; pitch: [5, 7, 9][Number(root.o.grain ?? 1)] ?? 7
        live: root.live; alive: root.alive; demo: root.demo; moving: root.awake; ink: root.ink; accent: root.mark
    }
    TapHandler { onTapped: { Players.toggle(); Sfx.play("press"); } }
}
