import QtQuick
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    TactileSurface {
        anchors.fill: parent; radius: root.corner; color: Theme.clear
        onClicked: Discord.open()
        AppIcon { id: ic; cls: "discord"; size: root.gw === 1 ? 44 : 48; x: root.gw === 1 ? (parent.width - size) / 2 : Theme.l; anchors.verticalCenter: parent.verticalCenter; opacity: Discord.running ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
        Rectangle { visible: scale > 0.01; scale: Discord.unread > 0 ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } width: Math.max(20, num.implicitWidth + 10); height: 20; radius: Theme.pill(20); color: root.mark; x: ic.x + ic.width - 12; y: ic.y - 6; Txt { id: num; anchors.centerIn: parent; text: String(Discord.unread || ""); kind: "mono"; strong: true; font.pixelSize: Theme.tS; color: root.mat === "red" ? Theme.accent : Theme.inkAccent } }
        Column {
            visible: root.gw > 1; anchors.verticalCenter: parent.verticalCenter; x: ic.x + ic.width + Theme.m; width: parent.width - x - Theme.l - (mic.visible ? mic.width : 0)
            Txt { width: parent.width; text: "Discord"; strong: true; color: root.ink }
            SwapTxt { width: parent.width; height: 18; text: Discord.state; color: root.ink2; pixelSize: Theme.tS }
        }
    }
    Btn { id: mic; visible: Discord.talking && root.gw > 1; anchors.right: parent.right; anchors.rightMargin: Theme.l; anchors.verticalCenter: parent.verticalCenter; size: 46; icon: Discord.micOff ? "micOff" : "mic"; look: Discord.micOff ? "accent" : "solid"; onClicked: Discord.toggleMic() }
}
