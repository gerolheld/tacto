import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "notif" }
    Group {
        readonly property var picked: Settings.v.notif_gameApps
        visible: Settings.v.notif_game === "apps"; objectName: "row:notif.gameApps"; title: L.t("Кому можно писать в игре"); order: 1; pad: Theme.s
        note: L.t("Здесь программы, которые уже присылали уведомления. Нужной нет: появится, как только что-нибудь пришлёт.")
        id: who
        Flow {
            width: parent.width; spacing: Theme.s
            Repeater { model: who.picked; Btn { required property string modelData; text: modelData; icon: "close"; look: "solid"; onClicked: Settings.set("notif.gameApps", who.picked.filter(a => a !== modelData)) } }
            Repeater { model: [...new Set(Notifs.list.map(n => n.app))].filter(a => a && !who.picked.includes(a)); Btn { required property string modelData; text: modelData; icon: "plus"; onClicked: Settings.set("notif.gameApps", who.picked.concat([modelData])) } }
        }
    }
}
