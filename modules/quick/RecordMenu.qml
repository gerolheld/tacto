import QtQuick
import qs.core
import qs.ui
import qs.services

// Меню записи под плитками: что пишем и со звуком ли. Выбор запоминается, остальное лежит в настройках.
Card {
    id: root
    height: col.implicitHeight + Theme.m * 2; color: Theme.raised
    component Flag: Btn {
        property string key
        readonly property bool val: Settings.v[key.replace(".", "_")]
        size: 36; look: val ? "solid" : "plain"; opacity: enabled ? 1 : 0.4; onClicked: Settings.set(key, !val)
    }
    component Line: Item {
        id: line
        property string name
        default property alias it: box.data
        width: col.width; height: 36
        Txt { text: line.name; dim: true; anchors.verticalCenter: parent.verticalCenter }
        Item { id: box; anchors.right: parent.right; width: childrenRect.width; height: parent.height }
    }
    Column {
        id: col
        x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2; spacing: Theme.s
        Item {
            width: parent.width; height: 30
            Txt { text: L.t("Запись экрана"); strong: true; anchors.verticalCenter: parent.verticalCenter }
            Btn { anchors.right: parent.right; size: 30; icon: "settings"; look: "ghost"; onClicked: Ctl.openSettings("rec") }
        }
        Flow {
            width: parent.width; spacing: Theme.s
            Flag { key: "rec.sound"; icon: "volume"; text: L.t("Звук") }
            Flag { key: "rec.mic"; icon: val ? "mic" : "micOff"; text: L.t("Микрофон"); enabled: !!Audio.source }
            Flag { key: "rec.cursor"; icon: "mouse"; text: L.t("Курсор") }
        }
        Txt { visible: Settings.v.rec_mic && Audio.micMuted; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.tS; color: Theme.warn; text: L.t("Микрофон сейчас выключен в системе, в записи его не будет слышно") }
        Line { name: L.t("Что писать"); Choice { thick: 36; options: [["screen", L.t("Экран")], ["region", L.t("Область")]]; value: Settings.v.rec_area; onPicked: v => Settings.set("rec.area", v) } }
        Line { name: L.t("Кадров в секунду"); Choice { thick: 36; options: [["30", "30"], ["60", "60"], ["120", "120"]]; value: Settings.v.rec_fps; onPicked: v => Settings.set("rec.fps", v) } }
        Btn { width: parent.width; size: 42; icon: "record"; look: "accent"; text: L.t("Начать запись"); onClicked: Recorder.start() }
    }
}
