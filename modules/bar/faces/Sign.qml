import QtQuick
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services
import "../drawers"

// Знак модуля: время, номер стола, значок. Один на все облики с составом «Ящиков».
Item {
    id: root
    property var bar
    property string part: ""
    property string mid: ""
    property bool hot: false
    property bool alert: false
    property color ink: Theme.text
    property real px: 18
    readonly property string sign: part === "status" ? bar.lead : part
    Loader { active: root.part === "clock"; anchors.centerIn: parent; sourceComponent: Hours { flat: !root.bar.vert && !root.bar.dial; px: Theme.tM; ink: root.ink; ink2: Theme.alpha(root.ink, 0.65) } }
    Txt { visible: root.part === "desks"; anchors.centerIn: parent; text: root.part === "desks" ? Spaces.mark(root.mid) : ""; kind: "mono"; strong: true; font.pixelSize: Theme.tS; color: root.ink; opacity: root.part === "desks" && Spaces.edgy(root.mid) && !root.hot && Spaces.current !== root.mid ? 0.45 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
    Txt { visible: root.part === "status" && root.sign === "layout"; anchors.centerIn: parent; text: root.bar.layoutCode; kind: "mono"; strong: true; font.pixelSize: Theme.tXs; color: root.ink }
    Icon {
        visible: name !== ""; anchors.centerIn: parent; size: root.px; color: root.ink; accent: !root.alert
        name: root.part === "desks" ? Spaces.icon(root.mid) : root.part === "clock" || root.part === "spotify" ? "" : root.part === "logo" || root.part === "power" ? root.part : root.part === "discord" ? Discord.talking ? Discord.micOff ? "micOff" : "mic" : "" : root.bar.signIcon(root.sign)
        opacity: root.part === "net" && !Net.online ? 0.5 : 1
    }
    Loader { // чужие значки без цвета, цвет приходит под курсором
        active: root.part === "spotify" || root.part === "discord" && !Discord.talking; anchors.centerIn: parent
        layer.enabled: Settings.v.bar_trayMono; layer.effect: MultiEffect { saturation: root.hot ? 0 : -1; Behavior on saturation { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
        sourceComponent: root.part === "spotify" ? art : app
        Component { id: art; SpotifyArt { side: root.px; round: true; dim: !Spotify.running } }
        Component { id: app; AppIcon { size: root.px; cls: "discord"; opacity: Discord.running ? 1 : 0.6 } }
    }
    Rectangle { visible: root.part === "discord"; width: 6; height: 6; radius: Theme.pill(6); color: Theme.accent; x: parent.width / 2 + 5; y: parent.height / 2 - 10; scale: Discord.unread > 0 ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
}
