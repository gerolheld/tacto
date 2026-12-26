import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// «Главное»: частое с других страниц. Настройки те же самые, живут они в своих разделах.
Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    StyleShelf { width: parent.width; mini: true; mine: true }
    Flow {
        width: parent.width; spacing: Theme.s
        Btn { icon: "edit"; text: L.t("Править панель"); look: "solid"; onClicked: { Ctl.settings = false; Ctl.editBar = true; } }
        Btn { icon: "widgets"; text: L.t("Расставить виджеты"); look: "solid"; onClicked: { Ctl.settings = false; Ctl.editWidgets = true; } }
        Btn { icon: "image"; text: L.t("Сменить обои"); onClicked: Ctl.openSettings("wall") }
        Btn { icon: "undo"; text: L.t("Вернуть прежний вид"); visible: Presets.canBack; onClicked: Presets.back() }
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
