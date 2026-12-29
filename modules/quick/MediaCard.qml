import QtQuick
import qs.core
import qs.ui
import qs.services

// Мини-плеер: обложка, название, кнопки, перемотка по точкам.
Rectangle {
    id: root
    radius: Theme.radiusL; color: Theme.raised; clip: true
    Finish {}
    Component.onCompleted: Players.watchers++
    Component.onDestruction: Players.watchers--
    readonly property bool wide: width > 230
    Cover {
        id: art
        x: Theme.m; y: Theme.m; side: 48; source: Players.art
        scale: Players.playing ? 1 : 0.9; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutBack } }
    }
    Column {
        x: art.x + art.width + Theme.s; anchors.verticalCenter: art.verticalCenter; width: parent.width - x - Theme.m
        SwapTxt { width: parent.width; height: 19; text: Players.title; strong: true }
        SwapTxt { width: parent.width; height: 17; text: Players.artist || L.t("Включи что-нибудь"); dim: true; pixelSize: Theme.tS }
    }
    Row {
        id: keys
        anchors.horizontalCenter: parent.horizontalCenter; y: 74; spacing: 6; enabled: Players.has
        Btn { icon: "prev"; size: 36; look: "ghost"; onClicked: Players.prev(); anchors.verticalCenter: parent.verticalCenter }
        Btn { icon: Players.playing ? "pause" : "play"; size: 44; look: Players.playing ? "accent" : "solid"; onClicked: Players.toggle() }
        Btn { icon: "next"; size: 36; look: "ghost"; onClicked: Players.next(); anchors.verticalCenter: parent.verticalCenter }
    }
    DotBar {
        id: line
        x: Theme.m; y: parent.height - 34; width: parent.width - Theme.m * 2; value: Players.progress; opacity: Players.length > 0 ? 1 : 0.35
        MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onPressed: e => { Sfx.play("tick"); Players.seek(Math.max(0, Math.min(1, (e.x - 8) / line.width))); } }
    }
    Txt { x: Theme.m; y: parent.height - 24; text: Players.length > 0 ? Players.time(Players.position) : ""; kind: "mono"; faint: true; font.pixelSize: Theme.tXs }
    Txt { anchors.right: parent.right; anchors.rightMargin: Theme.m; y: parent.height - 24; text: Players.length > 0 ? Players.time(Players.length) : ""; kind: "mono"; faint: true; font.pixelSize: Theme.tXs }
}
