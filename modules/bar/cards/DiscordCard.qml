import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    property var bar
    property var pop
    width: 320; spacing: Theme.m
    Item {
        width: parent.width; height: 40
        AppIcon { size: 36; cls: "discord"; anchors.verticalCenter: parent.verticalCenter }
        Txt { x: 48; y: 0; text: "Discord"; strong: true; font.pixelSize: Theme.tL }
        SwapTxt { x: 48; y: 22; width: parent.width - 48; height: 18; text: Discord.state; dim: true; pixelSize: Theme.tS }
    }
    Column {
        visible: Discord.talking; width: parent.width; spacing: Theme.s
        Btn { width: parent.width; size: 44; icon: Discord.micOff ? "mic" : "micOff"; text: Discord.micOff ? L.t("Включить микрофон") : L.t("Заглушить микрофон"); look: Discord.micOff ? "accent" : "solid"; onClicked: Discord.toggleMic() }
        Txt { width: parent.width; wrapMode: Text.Wrap; text: L.t("Собеседники тебя не слышат, но значок микрофона внутри Discord не меняется"); faint: true; font.pixelSize: Theme.tS }
    }
    Repeater {
        model: Discord.notes.slice(0, 3)
        ListRow { required property var modelData; width: root.width; thick: 48; icon: "bell"; title: modelData.title; sub: modelData.body.replace(/<[^>]+>/g, "").split("\n")[0]; onClicked: { Notifs.open(modelData); root.pop.close(); } }
    }
    Btn { width: parent.width; size: 40; icon: "right"; text: Discord.running ? L.t("Открыть Discord") : L.t("Запустить Discord"); look: Discord.running ? "plain" : "solid"; enabled: Discord.installed || Discord.running; onClicked: { Discord.open(); root.pop.close(); } }
}
