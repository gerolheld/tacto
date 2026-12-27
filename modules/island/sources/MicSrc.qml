import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// Кто-то слушает микрофон. Наш собственный замер полосок сюда не попадает.
Source {
    id: root
    sid: "mic"; icon: "mic"
    readonly property var apps: Audio.recorders.filter(n => !/cava|quickshell|^qs$|gpu-screen/i.test((n.properties?.["application.process.binary"] ?? "") + " " + n.name + " " + Audio.appName(n)) && !(Isle.takes("discord") && Discord.mine(n)))
    on: apps.length > 0; alert: !Audio.micMuted
    onOnChanged: if (on) poke()
    function middle() { Audio.toggleMic(); }
    function turned(n) { Audio.setMic(Audio.micVolume + n * 0.05); }
    readonly property string who: apps.length ? Audio.appName(apps[0]) : ""
    small: Component { Row { spacing: Theme.s; leftPadding: Theme.xs; rightPadding: Theme.s; Icon { anchors.verticalCenter: parent.verticalCenter; name: Audio.micMuted ? "micOff" : "mic"; size: 18 } Txt { anchors.verticalCenter: parent.verticalCenter; text: root.who; font.pixelSize: Theme.tS; width: Math.min(120, implicitWidth) } } }
    wide: Component { Row { spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s; Icon { anchors.verticalCenter: parent.verticalCenter; name: "mic"; size: 22 } Txt { anchors.verticalCenter: parent.verticalCenter; text: root.who + L.t(" слушает микрофон"); strong: true } } }
    card: Component {
        Column {
            width: 340; spacing: Theme.m; Component.onCompleted: Audio.fresh()      // могли заглушить и мимо нас
            Txt { text: Audio.micMuted ? L.t("Микрофон выключен") : L.t("Микрофон включён"); strong: true; font.pixelSize: Theme.tL }
            Repeater { model: root.apps; Txt { required property var modelData; text: Audio.appName(modelData); dim: true } }
            Slider { width: parent.width; thick: 42; from: 0; to: 100; step: 5; icon: "mic"; value: Math.round(Audio.micVolume * 100); onMoved: v => Audio.setMic(v / 100) }
            Btn { width: parent.width; size: 42; icon: Audio.micMuted ? "mic" : "micOff"; text: Audio.micMuted ? L.t("Включить") : L.t("Выключить для всех"); look: Audio.micMuted ? "solid" : "accent"; onClicked: Audio.toggleMic() }
        }
    }
}
