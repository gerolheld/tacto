import QtQuick
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services

// Discord на панели. В разговоре показывает микрофон, иначе значок и точку, если есть непрочитанное.
// В разговоре и при новых сообщениях показывается сам.
Part {
    id: root
    want: Discord.on && Discord.installed ? slim ? cell : t : 0
    ping: Discord.talking || Discord.unread > 0
    TactileSurface {
        id: b
        anchors.centerIn: parent; width: root.want; height: root.want; radius: root.rad(root.want); color: Discord.talking && !Discord.micOff ? Theme.control : root.bar.face; lineColor: root.bar.faceLine; visible: root.want > 0
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("discord", b) : root.bar.leave(b)
        onClicked: root.tap(() => Discord.talking ? Discord.toggleMic() : Discord.open())
        onSecondary: Discord.open()
        AppIcon { anchors.centerIn: parent; size: Math.round(root.want * (root.slim ? 0.72 : 0.5)); cls: "discord"; layer.enabled: Settings.v.bar_trayMono; layer.effect: MultiEffect { saturation: -1 + b.hoverAmount } opacity: Discord.talking ? 0 : Discord.running ? 1 : 0.45 + 0.4 * b.hoverAmount; scale: Discord.talking ? 0.5 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        Icon { anchors.centerIn: parent; size: Math.round(root.want * (root.slim ? 0.62 : 0.4)); name: Discord.micOff ? "micOff" : "mic"; color: Theme.text; opacity: Discord.talking ? 1 : 0; scale: Discord.talking ? 1 : 0.5; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        Rectangle { // непрочитанное: точка, под курсором раскрывается в число
            readonly property bool on: Discord.unread > 0
            readonly property bool full: b.hovered
            width: full ? Math.max(15, num.implicitWidth + 8) : 7; height: full ? 15 : 7; radius: Theme.pill(height); color: Theme.accent; x: parent.width - width; y: 0; scale: on ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
            Behavior on width { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } Behavior on height { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            Txt { id: num; visible: parent.full; anchors.centerIn: parent; text: Discord.unread > 9 ? "9+" : String(Discord.unread || ""); kind: "mono"; strong: true; font.pixelSize: Theme.tXs; color: Theme.inkAccent }
        }
    }
}
