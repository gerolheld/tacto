import QtQuick
import Quickshell.Widgets
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    readonly property bool disc: gh === 1 || o.face !== "cover"
    readonly property bool full: !disc && Players.art !== "" && gh > 1
    readonly property color on: full ? Theme.inkAccent : root.ink
    Watch { target: Players; active: root.live }
    ClippingRectangle {
        anchors.fill: parent; radius: Theme.radiusL; color: Theme.clear; visible: opacity > 0; opacity: root.full ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
        Image { anchors.fill: parent; source: Players.art; fillMode: Image.PreserveAspectCrop; sourceSize.width: 700; asynchronous: !String(source).startsWith("image:"); scale: Players.playing ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.slowMs * 2); easing.type: Easing.OutCubic } } }
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Theme.alpha(Theme.scrim, 0.25) } GradientStop { position: 1; color: Theme.alpha(Theme.scrim, 1.4) } } }
    }
    Loader { active: root.disc; anchors.fill: parent; sourceComponent: Deck { w: root } }
    Item {
        visible: root.gw > 1 && !root.disc; anchors.fill: parent; anchors.margins: Theme.l
        Cover { id: art; visible: !root.full; side: root.gh > 1 ? 76 : parent.height; radius: Theme.radiusM; source: Players.art }
        Column {
            id: names
            x: art.visible ? art.width + Theme.m : 0; width: parent.width - x; y: root.gh > 1 ? (root.full ? parent.height - 128 : 16) : 0
            SwapTxt { width: parent.width; height: 22; text: Players.title; strong: true; color: root.on; pixelSize: root.gw > 2 ? Theme.tL : Theme.tM }
            SwapTxt { width: parent.width; height: 18; text: Players.artist || L.t("Включи что-нибудь"); color: Theme.alpha(root.on, 0.65); pixelSize: Theme.tS }
        }
        Row {
            enabled: Players.has; spacing: Theme.s; y: parent.height - height - (root.gh > 1 ? 22 : 0)
            x: root.gh > 1 ? (root.full ? 0 : (parent.width - width) / 2) : names.x
            Btn { icon: "prev"; size: root.gh > 1 ? 42 : 34; look: "ghost"; ink: root.on; onClicked: Players.prev(); anchors.verticalCenter: parent.verticalCenter }
            Btn { icon: Players.playing ? "pause" : "play"; size: root.gh > 1 ? 52 : 40; look: Players.playing ? "accent" : "solid"; onClicked: Players.toggle() }
            Btn { icon: "next"; size: root.gh > 1 ? 42 : 34; look: "ghost"; ink: root.on; onClicked: Players.next(); anchors.verticalCenter: parent.verticalCenter }
        }
        DotBar { visible: root.gh > 1; width: parent.width; anchors.bottom: parent.bottom; value: Players.progress; onColor: root.on; offColor: Theme.alpha(root.on, 0.2); MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onPressed: e => { Sfx.play("tick"); Players.seek(Math.max(0, Math.min(1, (e.x - 8) / parent.width))); } } }
    }
}
