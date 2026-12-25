import QtQuick
import Quickshell
import qs.core
import qs.services

// Обложка Spotify, а без неё значок программы.
Cover {
    id: root
    property bool round: false
    property bool dim: false
    property real rad: round ? Theme.pill(side) : Theme.radiusS
    radius: rad; source: Spotify.art; px: 320; note: !Spotify.entry; opacity: dim ? 0.45 : 1
    Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
    Image { z: -1; anchors.fill: parent; anchors.margins: root.round ? 0 : root.side * 0.16; visible: String(Spotify.art) === ""; source: Spotify.entry?.icon ? Quickshell.iconPath(Spotify.entry.icon, true) : ""; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectFit; mipmap: true }
}
