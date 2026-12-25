import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    component Dev: Column {
        id: dv
        property var node
        property bool on: false
        property string icon: ""
        signal use()
        width: parent ? parent.width : 0; spacing: Theme.s; bottomPadding: Theme.s
        ListRow { width: parent.width; thick: 46; icon: dv.icon; title: Audio.title(dv.node); sub: dv.on ? L.t("Используется") : L.t("Нажми, чтобы выбрать"); active: dv.on; onClicked: dv.use() }
    }
    Group {
        title: L.t("Выход"); pad: Theme.m
        Column {
            width: parent.width; spacing: Theme.s
            Slider { width: parent.width; from: 0; to: 100; step: 5; icon: Audio.icon; value: Math.round(Audio.volume * 100); onMoved: v => Audio.setVolume(v / 100) }
            Repeater { model: Audio.sinks; Dev { required property var modelData; node: modelData; on: modelData === Audio.sink; icon: /head|наушн/i.test(Audio.title(modelData)) ? "headphones" : "volume"; onUse: Audio.useSink(modelData) } }
        }
    }
    Group {
        title: L.t("Микрофон"); order: 1; pad: Theme.m
        Column {
            width: parent.width; spacing: Theme.s
            Slider { width: parent.width; from: 0; to: 100; step: 5; icon: Audio.micMuted ? "micOff" : "mic"; value: Math.round(Audio.micVolume * 100); enabled: !!Audio.source; onMoved: v => Audio.setMic(v / 100) }
            Repeater { model: Audio.sources; Dev { required property var modelData; node: modelData; on: modelData === Audio.source; icon: "mic"; onUse: Audio.useSource(modelData) } }
        }
    }
    Group {
        title: L.t("Программы"); order: 2; pad: Theme.m
        Column {
            width: parent.width; spacing: Theme.s
            Txt { visible: Audio.streams.length === 0; text: L.t("Сейчас никто не играет"); dim: true }
            Repeater {
                model: Audio.streams
                Row {
                    id: st
                    required property var modelData
                    width: parent.width; spacing: Theme.m
                    Image { width: 24; height: 24; sourceSize: Qt.size(48, 48); source: Audio.appIcon(st.modelData); anchors.verticalCenter: parent.verticalCenter }
                    Txt { width: 180; text: Audio.appName(st.modelData); anchors.verticalCenter: parent.verticalCenter }
                    Slider { width: parent.width - 24 - 180 - 38 - Theme.m * 3; thick: 34; from: 0; to: 100; step: 5; value: Math.round((st.modelData.audio?.volume ?? 0) * 100); onMoved: v => st.modelData.audio.volume = v / 100 }
                    Btn { icon: st.modelData.audio?.muted ? "volumeMute" : "volume"; size: 34; onClicked: st.modelData.audio.muted = !st.modelData.audio.muted }
                }
            }
        }
    }
}
