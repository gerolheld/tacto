import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// Разговор в Discord. Сообщения Discord показывает отдельный NotifSrc с group: "discord".
Source {
    id: root
    sid: "discord"; icon: Discord.micOff ? "micOff" : "headphones"; wideMs: 1800
    on: Discord.talking; alert: Discord.micOff
    onOnChanged: if (on) poke()
    property int secs: 0
    Timer { interval: 1000; repeat: true; running: root.on && root.looking; triggeredOnStart: true; onTriggered: root.secs = Math.round((Date.now() - Discord.since) / 1000) }
    function middle() { Discord.toggleMic(); }
    small: Component { Row { spacing: Theme.s; leftPadding: Theme.xs; rightPadding: Theme.s; AppIcon { cls: "discord"; size: 20; anchors.verticalCenter: parent.verticalCenter } Txt { anchors.verticalCenter: parent.verticalCenter; text: Players.time(root.secs); kind: "mono"; strong: true } Icon { visible: Discord.micOff; name: "micOff"; size: 17; anchors.verticalCenter: parent.verticalCenter } } }
    wide: Component { Row { spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s; AppIcon { cls: "discord"; size: 24; anchors.verticalCenter: parent.verticalCenter } Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Разговор в Discord"); strong: true } } }
    card: Component {
        Item {
            implicitWidth: 360; implicitHeight: Discord.micOff ? 158 : 102
            AppIcon { cls: "discord"; size: 40 }
            Txt { x: 54; text: L.t("Разговор в Discord"); strong: true; font.pixelSize: Theme.tL }
            SwapTxt { x: 54; y: 24; width: 240; height: 18; text: Discord.micOff ? L.t("Микрофон заглушён") : L.t("Тебя слышно"); dim: true; pixelSize: Theme.tS }
            Txt { anchors.right: parent.right; text: Players.time(root.secs); kind: "mono"; font.pixelSize: Theme.tL }
            Row { y: 58; spacing: Theme.s; Btn { size: 44; width: 220; icon: Discord.micOff ? "mic" : "micOff"; text: Discord.micOff ? L.t("Включить микрофон") : L.t("Заглушить"); look: Discord.micOff ? "accent" : "solid"; onClicked: Discord.toggleMic() } Btn { size: 44; text: L.t("Открыть"); onClicked: Discord.open() } }
            Txt { y: 114; visible: opacity > 0.01; opacity: Discord.micOff ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } width: parent.width; wrapMode: Text.Wrap; text: L.t("Собеседники тебя не слышат, но значок микрофона внутри Discord не меняется"); faint: true; font.pixelSize: Theme.tS }
        }
    }
}
