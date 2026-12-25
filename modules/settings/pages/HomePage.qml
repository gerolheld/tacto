import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// «Главное»: частое с других страниц. Настройки те же самые, живут они в своих разделах.
Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onDestruction: Presets.leave()
    Txt { text: L.t("Пресеты"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Grid {
        id: grid
        readonly property real side: (width - Theme.m * (columns - 1)) / columns
        width: parent.width; columns: Math.max(3, Math.floor((width + Theme.m) / 160)); spacing: Theme.m
        Repeater {
            model: Presets.list
            Appear {
                id: ap
                required property var modelData
                required property int index
                order: index * 0.6; width: grid.side; height: card.height
                PresetCard { id: card; preset: ap.modelData; mini: true; width: grid.side; height: 40 + 112 * k }
            }
        }
    }
    Flow {
        width: parent.width; spacing: Theme.s
        Btn { icon: "edit"; text: L.t("Править панель"); look: "solid"; onClicked: { Ctl.settings = false; Ctl.editBar = true; } }
        Btn { icon: "widgets"; text: L.t("Расставить виджеты"); look: "solid"; onClicked: { Ctl.settings = false; Ctl.editWidgets = true; } }
        Btn { icon: "undo"; text: L.t("Вернуть предыдущий пресет"); visible: Presets.canBack; onClicked: Presets.back() }
    }
    component Rows: Group {
        id: g
        property var keys: []
        Repeater {
            model: g.keys
            Column {
                required property string modelData
                required property int index
                width: parent ? parent.width : 0
                Rectangle { visible: parent.index > 0; x: Theme.l; width: parent.width - Theme.l * 2; height: Theme.lineW; color: Theme.line; opacity: 0.7 }
                SetRow { key: parent.modelData; name: key === "bar.look" ? L.t("Облик панели") : L.t(it.n) }
            }
        }
    }
    Rows { title: L.t("Облик"); order: 2; keys: ["look.mode", "look.accent", "look.fontScale", "bar.look", "look.lang"] }
    Rows { title: L.t("Работа"); order: 3; keys: ["perf.profile", "notif.dnd", "motion.on", "sfx.on"] }
}
