import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Txt { visible: Perf.paused; text: L.t("Сейчас игра: ") + Perf.gameName + L.t(". Обои, виджеты и анимации на паузе, профиль прежний."); dim: true; leftPadding: Theme.s }
    AutoPage { page: "pause"; base: 0 }
    // Список программ: выбранные с крестиком, открытые сейчас с плюсом
    component Picks: Flow {
        id: pk
        property string key: ""
        property var foe: []             // выбранное в соседнем списке: одна программа в двух сразу быть не может
        readonly property var list: Settings.v[key.replace(".", "_")]
        width: parent.width; spacing: Theme.s
        Repeater { model: ScriptModel { values: pk.list } Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "close"; look: "solid"; onClicked: Settings.set(pk.key, pk.list.filter(a => a !== modelData)) } }
        Repeater {
            model: ScriptModel { values: [...new Set(Hyprland.toplevels.values.map(t => t.lastIpcObject?.class).filter(c => c && c !== "tacto" && !pk.list.includes(c) && !pk.foe.includes(c)))] }
            Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "plus"; onClicked: Settings.set(pk.key, pk.list.concat([modelData])) }
        }
    }
    Group {
        objectName: "row:perf.apps"; title: L.t("Свои игры"); order: 1; pad: Theme.s
        note: L.t("Игры Steam и gamescope узнаются сами. Сюда добавляй остальное: открой программу и выбери её.")
        Picks { key: "perf.apps"; foe: Settings.v.perf_notGames }
    }
    Group {
        objectName: "row:perf.notGames"; title: L.t("Не считать игрой"); order: 2; pad: Theme.s
        note: L.t("Программы Windows tacto тоже принимает за игры. Лаунчер или другую программу впиши сюда: открой её и выбери.")
        Picks { key: "perf.notGames"; foe: Settings.v.perf_apps }
    }
}
