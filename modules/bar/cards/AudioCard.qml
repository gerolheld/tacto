import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    property var bar
    property var pop
    width: 320; spacing: Theme.s
    CardHead { width: parent.width; title: L.t("Звук"); sub: Audio.title(Audio.sink); page: "audio" }
    Slider { width: parent.width; from: 0; to: 100; step: 5; wheelStep: 5; value: Math.round(Audio.volume * 100); icon: Audio.icon; onMoved: v => Audio.setVolume(v / 100) }
    Slider { width: parent.width; from: 0; to: 100; step: 5; value: Math.round(Audio.micVolume * 100); icon: Audio.micMuted ? "micOff" : "mic"; fill: Theme.text2; onMoved: v => Audio.setMic(v / 100); enabled: !!Audio.source }
    Item { width: 1; height: 2 }
    Repeater {
        model: Audio.sinks
        ListRow {
            required property var modelData
            width: root.width; thick: 44; active: modelData === Audio.sink
            icon: /head|наушн/i.test(Audio.title(modelData)) ? "headphones" : /hdmi|display/i.test(modelData.name) ? "monitor" : "volume"
            title: Audio.title(modelData); onClicked: Audio.useSink(modelData)
        }
    }
    Row {
        spacing: Theme.s
        Btn { text: Audio.muted ? L.t("Включить звук") : L.t("Без звука"); icon: Audio.muted ? "volume" : "volumeMute"; look: Audio.muted ? "solid" : "plain"; onClicked: Audio.toggleMute() }
        Btn { text: L.t("Микрофон"); enabled: !!Audio.source?.audio; icon: Audio.micMuted ? "micOff" : "mic"; look: Audio.micMuted ? "plain" : "solid"; onClicked: Audio.toggleMic() }
    }
}
