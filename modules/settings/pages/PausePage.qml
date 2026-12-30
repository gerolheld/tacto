import QtQuick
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
    Group {
        objectName: "row:perf.apps"; title: L.t("Свои игры"); order: 1; pad: Theme.s
        note: L.t("Игры Steam и gamescope узнаются сами. Сюда добавляй остальное: открой программу и выбери её.")
        Flow {
            width: parent.width; spacing: Theme.s
            Repeater { model: Settings.v.perf_apps; Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "close"; look: "solid"; onClicked: Settings.set("perf.apps", Settings.v.perf_apps.filter(a => a !== modelData)) } }
            Repeater {
                model: [...new Set(Hyprland.toplevels.values.map(t => t.lastIpcObject?.class).filter(c => c && c !== "tacto" && !Settings.v.perf_apps.includes(c)))]
                Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "plus"; onClicked: Settings.set("perf.apps", Settings.v.perf_apps.concat([modelData])) }
            }
        }
    }
}
